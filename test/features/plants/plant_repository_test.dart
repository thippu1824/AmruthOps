import 'package:amruth_ops/features/plants/data/plant_api.dart';
import 'package:amruth_ops/features/plants/data/plant_repository.dart';
import 'package:amruth_ops/features/plants/models/plant_page.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/plant_test_support.dart';

void main() {
  test('returns server paging and search result metadata', () async {
    final dio = _dio(
      (request) async => jsonResponse(
        plantPageJson(
          content: [plantJson(plantName: 'Search Result')],
          page: 2,
          size: 10,
          totalElements: 25,
          totalPages: 3,
          first: false,
          last: true,
        ),
      ),
    );
    final repository = PlantRepository(PlantApi(dio));

    final page = await repository.list((
      page: 2,
      size: 10,
      search: 'result',
      active: true,
      sortBy: 'plantName',
      direction: 'ASC',
    ));

    expect(page.content.single.plantName, 'Search Result');
    expect(page.totalElements, 25);
    expect(page.page, 2);
    expect(page.first, isFalse);
    expect(page.last, isTrue);
  });

  test('maps backend validation and duplicate-code errors', () async {
    final dio = _dio(
      (request) async => jsonResponse({
        'timestamp': '2026-01-01T00:00:00Z',
        'status': 400,
        'code': 'VALIDATION_ERROR',
        'message': 'Request validation failed',
        'fieldErrors': {'plantName': 'must not be blank'},
        'path': '/api/plants',
      }, statusCode: 400),
    );
    final repository = PlantRepository(PlantApi(dio));

    await expectLater(
      repository.create(plantCode: 'PLANT-1', plantName: ''),
      throwsA(
        isA<PlantRepositoryException>()
            .having((error) => error.statusCode, 'statusCode', 400)
            .having(
              (error) => error.fieldErrors['plantName'],
              'plantName error',
              'must not be blank',
            ),
      ),
    );

    final duplicateDio = _dio(
      (request) async => jsonResponse({
        'timestamp': '2026-01-01T00:00:00Z',
        'status': 409,
        'code': 'CONFLICT',
        'message': 'Plant code is already in use',
        'fieldErrors': {},
        'path': '/api/plants',
      }, statusCode: 409),
    );
    await expectLater(
      PlantRepository(PlantApi(duplicateDio))
          .create(plantCode: 'PLANT-1', plantName: 'North Plant'),
      throwsA(
        isA<PlantRepositoryException>()
            .having((error) => error.statusCode, 'statusCode', 409)
            .having(
              (error) => error.message,
              'message',
              'Plant code is already in use',
            ),
      ),
    );
  });

  test('maps server and network failures to safe messages', () async {
    final serverRepository = PlantRepository(
      PlantApi(_dio((request) async => jsonResponse({}, statusCode: 500))),
    );
    await expectLater(
      serverRepository.list(_query),
      throwsA(
        isA<PlantRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('server'),
        ),
      ),
    );

    final networkDio = Dio(BaseOptions(baseUrl: 'https://unit.test/api'))
      ..httpClientAdapter = RecordingHttpAdapter((request) async {
        throw DioException(
          requestOptions: request,
          type: DioExceptionType.connectionError,
        );
      });
    await expectLater(
      PlantRepository(PlantApi(networkDio)).list(_query),
      throwsA(
        isA<PlantRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('connection'),
        ),
      ),
    );
  });
}

const PlantQuery _query = (
  page: 0,
  size: 20,
  search: '',
  active: null,
  sortBy: 'plantName',
  direction: 'ASC',
);

Dio _dio(Future<ResponseBody> Function(RequestOptions) respond) =>
    Dio(BaseOptions(baseUrl: 'https://unit.test/api'))
      ..httpClientAdapter = RecordingHttpAdapter(respond);
