import 'package:amruth_ops/features/plants/data/plant_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/plant_test_support.dart';

void main() {
  late Dio dio;
  late RecordingHttpAdapter adapter;
  late PlantApi api;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'https://unit.test/api'));
    adapter = RecordingHttpAdapter((request) async {
      if (request.method == 'GET' && request.uri.path.endsWith('/plants')) {
        return jsonResponse(
          plantPageJson(
            content: [
              plantJson(),
              plantJson(id: 2, plantCode: 'SOUTH-02'),
            ],
            totalElements: 21,
            totalPages: 2,
          ),
        );
      }
      if (request.method == 'POST') return jsonResponse(plantJson());
      return jsonResponse(plantJson(id: 4));
    });
    dio.httpClientAdapter = adapter;
    api = PlantApi(dio);
  });

  test('lists plants using supported filters and parses pagination', () async {
    final page = await api.list((
      page: 1,
      size: 20,
      search: ' north ',
      active: false,
      sortBy: 'plantName',
      direction: 'ASC',
    ));

    expect(page.content, hasLength(2));
    expect(page.page, 0);
    expect(page.totalElements, 21);
    expect(page.totalPages, 2);
    expect(page.last, isTrue);
    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.path, '/api/plants');
    expect(request.queryParameters['page'], 1);
    expect(request.queryParameters['size'], 20);
    expect(request.queryParameters['search'], 'north');
    expect(request.queryParameters['active'], false);
    expect(request.queryParameters['sortBy'], 'plantName');
    expect(request.queryParameters['direction'], 'ASC');
  });

  test('omits unset search and active filters', () async {
    await api.list((
      page: 0,
      size: 20,
      search: ' ',
      active: null,
      sortBy: 'plantName',
      direction: 'ASC',
    ));

    expect(
      adapter.requests.single.queryParameters.containsKey('search'),
      isFalse,
    );
    expect(
      adapter.requests.single.queryParameters.containsKey('active'),
      isFalse,
    );
  });

  test(
    'gets a plant and sends exact create, update, and status payloads',
    () async {
      final plant = await api.get(4);
      expect(plant.id, 4);

      await api.create(
        plantCode: ' NEW-01 ',
        plantName: ' New Plant ',
        description: ' Primary site ',
      );
      await api.update(id: 4, plantCode: 'EDIT-04', plantName: 'Edited Plant');
      await api.updateStatus(id: 4, active: false);

      expect(adapter.requests.map((request) => request.method), [
        'GET',
        'POST',
        'PUT',
        'PATCH',
      ]);
      expect(adapter.requests[1].uri.path, '/api/plants');
      expect(adapter.requests[1].data, {
        'plantCode': 'NEW-01',
        'plantName': 'New Plant',
        'description': 'Primary site',
      });
      expect(adapter.requests[2].uri.path, '/api/plants/4');
      expect(adapter.requests[2].data, {
        'plantCode': 'EDIT-04',
        'plantName': 'Edited Plant',
        'description': null,
      });
      expect(adapter.requests[3].uri.path, '/api/plants/4/status');
      expect(adapter.requests[3].data, {'active': false});
    },
  );
}
