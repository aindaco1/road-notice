"""Select existing road-zone test cases from a trusted Curvature KMZ. Offline only."""
import argparse
import re
import zipfile
from xml.etree import ElementTree

from camera_data import ROOT, read, write

SNAPSHOT = 'cameras-2026-12-21-a6bbb0f1a580-762f4b87.json'
SOURCE = 'https://kml.roadcurvature.com/north_america/us/new-mexico.c_300.kmz'


def way_scores(kmz):
    scores = {}
    with zipfile.ZipFile(kmz) as archive:
        item, = [f for f in archive.infolist() if f.filename.endswith('.kml')]
        if item.file_size > 128 * 1024**2:
            raise ValueError('Use the state-level KMZ')
        with archive.open(item) as stream:
            for _, element in ElementTree.iterparse(stream):
                if not element.tag.endswith('}Placemark'):
                    continue
                details = element.findtext('{*}description') or ''
                score = re.search(r'Curvature: ([0-9.]+)', details)
                if score:
                    for way in re.findall(r'openstreetmap\.org/way/(\d+)', details):
                        key = 'osm/way/' + way
                        scores[key] = max(scores.get(key, 0), float(score[1]))
                element.clear()
    return scores


def sample(kmz):
    scores = way_scores(kmz)
    matches = []
    for camera in read(ROOT / 'Data/Published' / SNAPSHOT)['cameras']:
        zone = camera.get('roadZone')
        if not zone or not zone['alternatives']:
            continue
        ways = scores.keys() & set(zone['sourceIDs'])
        if ways:
            score, way = max((scores[w], w) for w in ways)
            matches.append(dict(id=camera['id'], way=way, score=score))
    if len(matches) < 10:
        raise ValueError('Too few matched zones. Check the KMZ source and schema.')
    return dict(snapshot=SNAPSHOT, source=SOURCE,
                attribution='Curvature by Adam Franco. © OpenStreetMap contributors, ODbL 1.0. https://www.openstreetmap.org/copyright',
                cases=sorted(matches, key=lambda m: (-m['score'], m['id']))[:10])


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('kmz')
    write(ROOT / 'Tests/Fixtures/curvature.json', sample(parser.parse_args().kmz))
