import copy
import datetime as dt
import pathlib
import sys
import tempfile
import unittest
from unittest.mock import patch
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[2]/'Scripts'))
import speed_limits as s
import fetch_speed_limits as fetch
from camera_data import write, UTC
NOW=dt.datetime(2026,9,15,tzinfo=UTC)
AT='2026-09-14T00:00:00Z'

def camera(**extra):
    return {'id':'osm-node-1','label':'Main Street','kind':'speed','geometry':[{'latitude':35.,'longitude':-106.}],
            'sourceIDs':['osm/node/1'],'travelBearing':0,**extra}

def road(**extra):
    return {'id':'osm/way/1','source':'osm','sourceURL':'https://example.org/road/1','names':['Main Street'],
            'geometry':[{'latitude':34.999,'longitude':-106.},{'latitude':35.001,'longitude':-106.}],
            'nodes':[],'tags':{},'limit':{'value':30,'unit':'mph'},'checkedAt':AT,**extra}

class Parsing(unittest.TestCase):
    def test_chicago_checks_the_school_and_park_rules_not_ticket_thresholds(self):
        faq=('What are the safety zone times and speed limits? School zones: '
             '20 mph speed limit when children are present, otherwise 30 mph. '
             'Park zones: cameras enforce posted speed limits, typically 30 mph. '
             'Will there be a warning period? 6 mph over.')
        with patch.object(fetch,'get',return_value=faq.encode()):
            self.assertEqual(fetch.chicago_policy()['value'],20)
        for changed in (faq.replace('20 mph','15 mph'),faq.replace('Park zones:', ''),faq.replace('30 mph','25 mph')):
            with patch.object(fetch,'get',return_value=changed.encode()), self.assertRaises(ValueError):
                fetch.chicago_policy()

    def test_units_and_thresholds(self):
        self.assertEqual(s.numeric('50'),{'value':50.,'unit':'km/h'})
        self.assertEqual(s.numeric('35 mph')['unit'],'mph')
        for bad in ('school','signals','none','35 + 10 mph','30 knots','100 mph','nan'):self.assertIsNone(s.numeric(bad))
    def test_conditional_minimum_never_maximum(self):
        v,e=s.tag_limit({'maxspeed':'35 mph','maxspeed:conditional':'20 mph @ (Mo-Fr 07:00-16:00); 15 mph @ (flashing)'})
        self.assertIsNone(e);self.assertEqual(v['value'],15);self.assertEqual(v['basis'],'conservative-lower-bound')
    def test_unknown_conditions_and_variable_fail_closed(self):
        for tags in ({'maxspeed':'35 mph','maxspeed:conditional':'signals @ (school)'},
                     {'maxspeed':'35 mph','maxspeed:variable':'yes'}, {'maxspeed:forward':'35 mph'},
                     {'maxspeed':'35 mph','maxspeed:conditional':'20 mph @ (school); none @ (night)'}):
            self.assertIsNone(s.tag_limit(tags)[0])
    def test_opposing_and_lane_limits_take_lower(self):
        v,_=s.tag_limit({'maxspeed:forward':'40 mph','maxspeed:backward':'30 mph'})
        self.assertEqual(v['value'],30)
        self.assertEqual(s.tag_limit({'maxspeed':'40 mph','maxspeed:lanes':'40 mph|25 mph'})[0]['value'],25)
    def test_overture_scopes(self):
        base={'max_speed':{'value':35,'unit':'mph'}}
        reduced={'max_speed':{'value':20,'unit':'mph'},'when':{'heading':'forward'}}
        self.assertEqual(s.overture_limit([base,reduced])[0]['value'],20)
        self.assertIsNone(s.overture_limit([reduced])[0])
        self.assertIsNone(s.overture_limit([{**base,'between':[.2,.8]}])[0])
        self.assertIsNone(s.overture_limit([{**base,'is_max_speed_variable':True}])[0])
    def test_road_ordinals_and_address(self):
        self.assertTrue(s.same_road('NM Highway 528 NE','NM 528'))
        self.assertTrue(s.same_road('1200 N Fourth Street','4th St NW'))
        self.assertEqual(s.camera_names(camera(label='E/B, Thunderbird Rd: 35th Ave to I-17')), {'thunderbird rd'})

class Matching(unittest.TestCase):
    def match(self,roads,c=None):return s.road_candidates(c or camera(),s.RoadIndex(roads),NOW)
    def test_named_aligned_road(self):
        values,_=self.match([road()]);self.assertEqual(values[0]['value'],30)
    def test_cross_street_is_not_the_monitored_road(self):
        self.assertFalse(self.match([road(names=['Other Street'])])[0])
    def test_direction_and_grade_separation(self):
        self.assertFalse(self.match([road(tags={'oneway':'-1'})])[0])
        self.assertFalse(self.match([road(tags={'bridge':'yes'})])[0])
        self.assertTrue(self.match([road(tags={'bridge':'yes'},nodes=[1])])[0])
    def test_parallel_unnamed_roads_are_ambiguous(self):
        other=road(id='osm/way/2',names=['Frontage Road'],geometry=[{'latitude':34.999,'longitude':-106.0001},{'latitude':35.001,'longitude':-106.0001}])
        self.assertFalse(self.match([road(),other],camera(label='Mapped camera'))[0])
    def test_same_named_carriageways_use_lower_bound_not_a_lane_guess(self):
        other=road(id='osm/way/2',limit={'value':25,'unit':'mph'},geometry=[{'latitude':34.999,'longitude':-106.00033},{'latitude':35.001,'longitude':-106.00033}])
        values,_=self.match([road(),other],camera(label='Mapped camera'))
        self.assertEqual(min(x['value'] for x in values),25)
        self.assertTrue(all(x['basis']=='conservative-lower-bound' for x in values))
        other['limit']=None;other['unavailableReason']='No road limit'
        self.assertFalse(self.match([road(),other],camera(label='Mapped camera'))[0])
    def test_unknown_segment_and_corridor_gaps_do_not_get_filled(self):
        unknown=road(id='osm/way/2',limit=None,unavailableReason='No road limit')
        self.assertFalse(self.match([road(),unknown])[0])
        c=camera(geometry=[{'latitude':35.,'longitude':-106.},{'latitude':35.005,'longitude':-106.}])
        self.assertFalse(self.match([road()],c)[0])
    def test_missing_attribute_on_same_other_provider_is_not_conflict(self):
        r=road(id='nyc/1',source='nyc-roads',limit=None,unavailableReason='No road limit')
        self.assertTrue(self.match([road(),r])[0])
        r['unavailableReason']='Unknown conditional limit value/unit'
        self.assertFalse(self.match([road(),r])[0])
    def test_expired_map_release(self):
        self.assertFalse(self.match([road(expiresAt='2026-09-01T00:00:00Z')])[0])
    def test_state_centerline_must_follow_the_whole_reviewed_corridor(self):
        mapped=road(limit=None,unavailableReason='No posted limit')
        area=camera(geometry=mapped['geometry'],sourceIDs=[mapped['id']])
        state=road(id='nmdot/1/0',source='nmdot-roads')
        self.assertEqual([v['sourceID'] for v in self.match([mapped,state],area)[0]],[state['id']])
        for change in (dict(names=['Side Street']),dict(checkedAt='2026-07-01T00:00:00Z'),
                       dict(geometry=[*state['geometry'][:1],area['geometry'][0] | {'latitude':35.}]),
                       dict(geometry=[p | {'longitude':-106.0002} for p in state['geometry']])):
            self.assertFalse(self.match([mapped,state | change],area)[0])
        self.assertFalse(self.match([mapped | {'unavailableReason':'Variable limit'},state],area)[0])
    def test_mobile_corridor_endpoints_do_not_match_cross_streets(self):
        area=camera(geometry=road()['geometry'],sourceIDs=['osm/node/1','osm/way/1'],travelBearing=None)
        opposite=road(id='osm/way/2',limit={'value':25,'unit':'mph'})
        cross=road(id='osm/way/3',names=['Side Street'],nodes=[1],limit=None)
        values,_=self.match([road(),opposite,cross],area)
        self.assertEqual({v['value'] for v in values},{25,30})

class Enrichment(unittest.TestCase):
    def test_conditional_camera_needs_a_current_base_and_a_current_rule(self):
        rule={'maxspeed:conditional':'20 mph @ (school days)'}
        self.assertIsNone(s.tag_limit(rule)[0])  # standalone road
        with tempfile.TemporaryDirectory() as t:
            root=pathlib.Path(t)
            for base,bound in ((30,20),(15,15)):
                r=road(limit={'value':base,'unit':'mph'})
                out=self.run_enrich(camera(),rule,root,roads=[r])
                self.assertEqual(out['speedLimit']['value'],bound)
                self.assertEqual(out['speedLimit']['basis'],'conservative-lower-bound')
                self.assertEqual(out['speedLimitEvidenceIDs'],['osm/node/1','osm/way/1'])
            self.assertNotIn('speedLimit',self.run_enrich(camera(),rule,root))
            self.assertNotIn('speedLimit',self.run_enrich(camera(),rule,root,roads=[road(checkedAt='2026-07-01T00:00:00Z')]))
            later=NOW+dt.timedelta(days=31)
            self.assertNotIn('speedLimit',self.run_enrich(camera(),rule,root,later,[road(checkedAt=s.stamp(later))]))

    def test_general_street_limit_cannot_quiet_a_school_or_average_speed_camera(self):
        with tempfile.TemporaryDirectory() as t:
            for tags in ({'note':'school zone'}, {'surveillance':'average_speed','maxspeed':'40 mph'},
                         {'maxspeed:forward':'30 mph'}, {'maxspeed:conditional':'signals @ (school)'}):
                self.assertNotIn('speedLimit',self.run_enrich(camera(),tags,pathlib.Path(t),roads=[road()]))

    def test_walter_join_is_specific_to_the_reviewed_approach(self):
        with tempfile.TemporaryDirectory() as t:
            root=pathlib.Path(t)
            write(root/'Data/SpeedLimits/abq-camera-limits.json',{'checkedAt':AT,'limits':[
                {'label':'Avenida Cesar Chavez at Walter','value':35,'unit':'mph'}]})
            for direction in ('eb','wb'):
                c=camera(id='abq-cesar-chavez-walter-possible-'+direction)
                out=self.run_enrich(c,{},root)
                self.assertEqual(out.get('speedLimit',{}).get('value'),35 if direction=='eb' else None)

    def test_field_observation_survives_review_without_changing_its_date(self):
        observation={'value':45,'unit':'mph','sourceID':'field/test/nb','sourceURL':'https://example.org/field',
                     'verifiedAt':AT,'evidence':'Owner verified posted limit for this approach'}
        with tempfile.TemporaryDirectory() as t:
            root=pathlib.Path(t)
            c=camera(speedLimitObservation=observation)
            out=self.run_enrich(copy.deepcopy(c),{},root)
            self.assertEqual(out['speedLimit']['value'],45)
            self.assertEqual(out['speedLimit']['basis'],'field-verified')
            self.assertEqual(out['speedLimit']['verifiedAt'],AT)
            self.assertEqual(out['speedLimit']['validUntil'],'2026-10-14T00:00:00Z')
            self.assertNotIn('speedLimit',self.run_enrich(camera(id='opposite'),{},root))
            for age in (29,31,180,730):
                later=self.run_enrich(copy.deepcopy(c),{},root,NOW+dt.timedelta(days=age))
                self.assertEqual(later['speedLimit'],out['speedLimit'])
                self.assertEqual(later['speedLimitObservation'],observation)
            self.assertEqual(self.run_enrich(copy.deepcopy(c),{'maxspeed':'45 mph'},root)['speedLimit'],out['speedLimit'])
            self.assertNotIn('speedLimit',self.run_enrich(copy.deepcopy(c),{},root,NOW-dt.timedelta(days=2)))
            self.assertEqual(self.run_enrich(copy.deepcopy(c),{'maxspeed':'35 mph'},root)['speedLimit']['value'],35)
            for tags,change in [({'maxspeed':'signals'},{}),({},dict(unit='knots')),({},dict(verifiedAt='invalid')),
                                ({},dict(conditional=True)),({},dict(evidence='')),({},dict(sourceID='agency/test'))]:
                rejected=self.run_enrich(camera(speedLimitObservation={**observation,**change}),tags,root)
                self.assertNotIn('speedLimit',rejected)
                self.assertNotIn('speedLimitObservation',rejected)
            out.pop('speedLimitObservation')
            self.assertNotIn('speedLimit',self.run_enrich(out,{},root))

    def test_new_lower_evidence_prevents_old_field_limit_returning_after_source_expiry(self):
        old={'value':45,'unit':'mph','sourceID':'field/test/nb','sourceURL':'https://example.org/field',
             'verifiedAt':'2025-01-01T00:00:00Z','evidence':'Approach sign'}
        holds={}
        with tempfile.TemporaryDirectory() as t:
            root=pathlib.Path(t)
            higher=self.run_enrich(camera(speedLimitObservation=old),{'maxspeed':'55 mph'},root,holds=holds)
            self.assertEqual(higher['speedLimit']['value'],45)
            self.assertEqual(higher['speedLimit']['verifiedAt'],old['verifiedAt'])
            c=self.run_enrich(camera(speedLimitObservation=old),{'maxspeed':'35 mph'},root,holds=holds)
            self.assertEqual(c['speedLimit']['basis'],'conservative-lower-bound')
            self.assertEqual(c['speedLimit']['value'],35)
            self.assertEqual(c['speedLimit']['verifiedAt'],AT)
            self.assertNotIn('speedLimitObservation',c)
            later=NOW+dt.timedelta(days=90)
            stale=self.run_enrich(camera(speedLimitObservation=old),{'maxspeed':'35 mph'},root,later,holds=holds)
            self.assertNotIn('speedLimit',stale)
            self.assertNotIn('speedLimitObservation',stale)
            replacement={**old,'value':35,'verifiedAt':AT}
            updated=self.run_enrich(camera(speedLimitObservation=replacement),{},root,later,holds=holds)
            self.assertEqual(updated['speedLimit']['value'],35)
            self.assertEqual(updated['speedLimit']['basis'],'field-verified')
            self.assertFalse(holds)

    def run_enrich(self,c,tags,root,now=NOW,roads=None,holds=None):
        docs=[{'osm3s':{'timestamp_osm_base':AT},'elements':[{'type':'node','id':1,'tags':tags}]}]
        with patch.object(s,'load_roads',return_value=roads or []):return s.enrich(root,[c],docs,now,field_holds=holds)[0][0]
    def test_provenance_is_reproducible_and_retains_oldest_shared_source_check(self):
        cameras=[camera(),camera(id='osm-node-2',sourceIDs=['osm/node/2'],geometry=[{'latitude':35.,'longitude':-105.}])]
        second=road(id='road/2',checkedAt='2026-09-13T00:00:00Z',geometry=[{'latitude':34.999,'longitude':-105.},{'latitude':35.001,'longitude':-105.}])
        extra=road(id='road/3',sourceURL='https://example.org/road/3')
        with tempfile.TemporaryDirectory() as t, patch.object(s,'load_roads',return_value=[road(),second,extra]):
            a=s.enrich(pathlib.Path(t),copy.deepcopy(cameras),[],NOW)[1]
            b=s.enrich(pathlib.Path(t),list(reversed(copy.deepcopy(cameras))),[],NOW)[1]
            self.assertEqual(a,b)
            self.assertEqual(next(x for x in a if x['url']=='https://example.org/road/1')['checkedAt'],'2026-09-13T00:00:00Z')
    def test_obsolete_road_shards_cannot_reintroduce_a_removed_limit(self):
        with tempfile.TemporaryDirectory() as t:
            root=pathlib.Path(t)
            write(root/'Data/SpeedLimits/osm-roads-old.json',{'checkedAt':AT,'elements':[{'type':'way','id':1,'tags':{'highway':'primary','maxspeed':'40 mph'},'geometry':[{'lat':35.,'lon':-106.},{'lat':35.01,'lon':-106.}]}]})
            write(root/'Data/SpeedLimits/osm-roads-current.json',{'checkedAt':AT,'elements':[]})
            write(root/'Data/Review/speed-limit-fetch.json',{'activeOSMShards':['osm-roads-current']})
            self.assertFalse(s.load_roads(root,NOW))
    def test_source_dates_and_expiry_do_not_renew_on_publish(self):
        with tempfile.TemporaryDirectory() as t:
            root=pathlib.Path(t);c=self.run_enrich(camera(),{'maxspeed':'30 mph'},root)
            self.assertEqual(c['speedLimit']['verifiedAt'],AT);self.assertEqual(c['speedLimit']['validUntil'],'2026-10-14T00:00:00Z')
            self.assertNotIn('speedLimit',self.run_enrich(c,{'maxspeed':'30 mph'},root,NOW+dt.timedelta(days=35)))
    def test_removed_or_unparsed_camera_value_revokes_previous_limit(self):
        with tempfile.TemporaryDirectory() as t:
            root=pathlib.Path(t);c=self.run_enrich(camera(),{'maxspeed':'30 mph'},root)
            self.assertNotIn('speedLimit',self.run_enrich(copy.deepcopy(c),{},root))
            self.assertNotIn('speedLimit',self.run_enrich(c,{'maxspeed':'signals'},root,roads=[road()]))
    def test_red_and_combined_never_receive_suppression(self):
        with tempfile.TemporaryDirectory() as t:
            for kind in ('redLight','speedAndRedLight'):
                self.assertNotIn('speedLimit',self.run_enrich(camera(kind=kind,speedLimit={'value':30}),{'maxspeed':'30 mph'},pathlib.Path(t)))
    def test_conflicts_take_lower_and_do_not_change_camera_identity(self):
        with tempfile.TemporaryDirectory() as t:
            c=self.run_enrich(camera(),{'maxspeed':'25 mph'},pathlib.Path(t),roads=[road()])
            self.assertEqual(c['speedLimit']['value'],25);self.assertEqual(c['speedLimit']['basis'],'conservative-lower-bound')
            self.assertEqual(c['sourceIDs'],['osm/node/1']);self.assertIn('osm/way/1',c['speedLimitEvidenceIDs'])
    def test_agency_removed_record_cannot_reapprove_retained_candidate(self):
        with tempfile.TemporaryDirectory() as t:
            root=pathlib.Path(t);write(root/'Data/source-registry.json',{'sources':[{'id':'dc','url':'https://example.org'}]})
            write(root/'Data/External/dc.json',{'checkedAt':AT,'cameras':[]})
            c=camera(agencyID='agency-dc-1',speedLimitCandidate={'value':35,'unit':'mph','sourceID':'dc/1','conditional':False})
            self.assertNotIn('speedLimit',self.run_enrich(c,{},root))
    def test_replaced_or_moved_agency_limit_does_not_renew_retained_value(self):
        with tempfile.TemporaryDirectory() as t:
            root=pathlib.Path(t);write(root/'Data/source-registry.json',{'sources':[{'id':'dc','url':'https://example.org'}]})
            old={'value':35,'unit':'mph','sourceID':'dc/1','conditional':False}
            c=camera(agencyID='agency-dc-1',speedLimitCandidate=old)
            latest=camera(id='agency-dc-1',speedLimitCandidate={**old,'value':25})
            write(root/'Data/External/dc.json',{'checkedAt':AT,'cameras':[latest]})
            self.assertEqual(self.run_enrich(c,{},root)['speedLimit']['value'],25)
            latest.pop('speedLimitCandidate');write(root/'Data/External/dc.json',{'checkedAt':AT,'cameras':[latest]})
            self.assertNotIn('speedLimit',self.run_enrich(c,{},root))
            latest['speedLimitCandidate']=old;latest['geometry'][0]['latitude']+=1
            write(root/'Data/External/dc.json',{'checkedAt':AT,'cameras':[latest]})
            self.assertNotIn('speedLimit',self.run_enrich(c,{},root))
    def test_longest_agency_prefix_and_exact_philadelphia_address(self):
        with tempfile.TemporaryDirectory() as t:
            root=pathlib.Path(t);write(root/'Data/source-registry.json',{'sources':[{'id':'philadelphia','url':'https://example.org'},{'id':'philadelphia-addresses','url':'https://example.org'}]})
            write(root/'Data/External/philadelphia-addresses.json',{'checkedAt':AT,'cameras':[camera(id='agency-philadelphia-addresses-100-n-broad-street')]})
            write(root/'Data/SpeedLimits/philadelphia-report-limits.json',{'checkedAt':AT,'limits':[{'label':'100 N. Broad Street','value':25,'unit':'mph'},{'label':'3600 S. Broad Street','value':35,'unit':'mph'}]})
            c=camera(agencyID='agency-philadelphia-addresses-100-n-broad-street',label='100 N. Broad Street · approximate location')
            self.assertEqual(self.run_enrich(c,{},root)['speedLimit']['value'],25)
            c=camera(agencyID='agency-philadelphia-addresses-110-n-broad-street',label='110 N. Broad Street · approximate location')
            self.assertNotIn('speedLimit',self.run_enrich(c,{},root))
    def test_school_feed_cannot_use_higher_street_limit_without_policy(self):
        with tempfile.TemporaryDirectory() as t:
            root=pathlib.Path(t);write(root/'Data/source-registry.json',{'sources':[{'id':'chicago-speed','url':'https://example.org'}]})
            c=camera(agencyID='agency-chicago-speed-1')
            write(root/'Data/External/chicago-speed.json',{'checkedAt':AT,'cameras':[camera(id='agency-chicago-speed-1')]})
            self.assertNotIn('speedLimit',self.run_enrich(c,{},root,roads=[road()]))
            write(root/'Data/SpeedLimits/chicago-school-park-policy.json',{'value':20,'checkedAt':AT})
            out=self.run_enrich(c,{},root,roads=[road()]);self.assertEqual(out['speedLimit']['value'],20)
            self.assertFalse(out['speedLimit']['conditional']);self.assertEqual(out['speedLimit']['semantics'],'conservative-suppression-bound')
            write(root/'Data/External/chicago-speed.json',{'checkedAt':AT,'cameras':[camera(id=c['agencyID'],label='Main Alley')]})
            self.assertNotIn('speedLimit',self.run_enrich(c,{},root,roads=[road()]))

if __name__=='__main__':unittest.main()
