import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:uuid/uuid.dart';
import 'package:zentinel/config/utils/helper.dart';
import 'package:zentinel/domain/datasources/technical_datasource.dart';
import 'package:zentinel/domain/entities/api_response.dart';
import 'package:zentinel/domain/entities/auditing_section.dart';
import 'package:zentinel/domain/entities/client_technical.dart';
import 'package:zentinel/domain/entities/graph_technical.dart';
import 'package:zentinel/domain/entities/history_status_project.dart';
import 'package:zentinel/domain/entities/inspection_support.dart';
import 'package:zentinel/domain/entities/location_technical.dart';
import 'package:zentinel/domain/entities/task_technical.dart';
import 'package:zentinel/domain/entities/tech_material.dart';
import 'package:zentinel/domain/entities/technical_record.dart';
import 'package:zentinel/domain/entities/technical_staff.dart';
import 'package:zentinel/presentation/widgets/widgets.dart';

class TechnicalImpl extends TechnicalDatasource {
  final Dio dio;

  TechnicalImpl({required this.dio});
  final uuid = Uuid().v4();

  @override
  Future<List<TaskTechnical>> getTaskTechnical(Map<String, dynamic> filters) async {
    final queryParams = <String, dynamic>{};

    if (filters['support'] != null) {
      queryParams['support'] = filters['support'];
    }

    if (filters['tech_assignments'] != null) {
      queryParams['tech_assignments'] = filters['tech_assignments'];
    }

    if (filters['locations'] != null) {
      queryParams['locations'] = filters['locations'];
    }

    if (filters['clients'] != null) {
      queryParams['clients'] = filters['clients'];
    }

    final response = await dio.get(
      '/rest/technical-control-api/v1.0/project',
      options: Options(
        headers: {'externalTransactionId': uuid, 'channel': 'ZENTINEL'},
      ),
      queryParameters: queryParams,
    );
    final List taskJson = response.data['data'];
    return taskJson.map((json) => TaskTechnical.fromJson(json)).toList();
  }

  @override
  Future<List<InspectionSupport>> getInspectionSupport(Map<String, dynamic> filters) async {
    final queryParams = <String, dynamic>{
      'type': filters['type'] ?? ['Soporte', 'Asistencia'],
    };

    if (filters['technical'] != null) {
      queryParams['technical'] = filters['technical'];
    }

    final response = await dio.get(
      '/rest/proxy-glpi-api/v1.0/inspection',
      options: Options(
        headers: {'externalTransactionId': uuid, 'channel': 'ZENTINEL'},
        // type=Soporte&type=Asistencia
        listFormat: ListFormat.multi,
      ),
      queryParameters: queryParams,
    );
    final List inspectionJson = response.data['data'] ?? [];
    return inspectionJson
        .map((json) => InspectionSupport.fromJson(json))
        .toList();
  }

  /// Registro de campo de un Soporte / Asistencia: va a proxy-glpi-ms
  /// `/register-technical` (POST nuevo, PUT al continuar uno incompleto).
  bool _isFieldRecord(Map<String, dynamic> data) => data['inspection_id'] != null;

  Future<ApiResponse<dynamic>> _sendFieldRecord(
    Map<String, dynamic> data, {
    required bool isUpdate,
  }) async {
    try {
      final images = (data['images'] as List?)?.whereType<Uint8List>().toList() ?? [];
      final materials = (data['materials'] as List? ?? [])
          .map((material) => {
                'material_id': material['id_equipment'],
                'quantity': material['quantity'],
              })
          .toList();

      final body = <String, dynamic>{
        'inspection_id': data['inspection_id'],
        'field_record': true,
        'description': data['resume'],
        'vehicle': data['vehicle'],
        'record_status': data['status'],
        'materials': materials,
        'user': data['user'],
        // Solo se guarda el personal si llega el campo
        if (data['technical_staff'] != null)
          'technical_staff': data['technical_staff'],
        if (isUpdate) 'id_management_technical': data['id_management_technical'],
      };

      final formData = FormData.fromMap({
        'data': jsonEncode(body),
        'channel': 'ZENTINEL',
        'externalTransactionId': data['external_transaction_id'] ?? Uuid().v4(),
      });

      for (var i = 0; i < images.length; i++) {
        formData.files.add(
          MapEntry(
            'files',
            MultipartFile.fromBytes(
              images[i],
              filename: 'registro_tecnico_$i.webp',
              contentType: MediaType('image', 'webp'),
            ),
          ),
        );
      }

      const path = '/rest/proxy-glpi-api/v1.0/register-technical';
      final response = isUpdate
          ? await dio.put(path, data: formData, options: onlyError())
          : await dio.post(path, data: formData, options: onlyError());

      final responseBody = response.data;

      return ApiResponse(
        success: response.statusCode == 200,
        errorCode: responseBody['error_code']?.toString(),
        message: responseBody['message'],
        data: responseBody['data'],
      );
    } catch (e) {
      print('Error al guardar registro de campo: $e');
      String messageError = "Error al guardar el registro";
      if (e is DioException) {
        if (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          rethrow;
        }
        messageError = e.response?.data["message"] ?? messageError;
      }
      return ApiResponse(
        success: false,
        errorCode: 'save_error',
        message: messageError,
      );
    }
  }

  @override
  Future<ApiResponse<dynamic>> saveTechnicalRecord(Map<String, dynamic> data) async {
    if (_isFieldRecord(data)) {
      return _sendFieldRecord(data, isUpdate: false);
    }
    try {
      final images = (data['images'] as List?)?.whereType<Uint8List>().toList() ?? [];
      final techRecordData = Map<String, dynamic>.from(data);
      techRecordData.remove('images');

      techRecordData['channel'] = 'ZENTINEL';

      final techRecordJson = jsonEncode(techRecordData);
      final techRecordBytes = utf8.encode(techRecordJson);

      final formData = FormData();

      // Agregar logbook_out
      formData.files.add(
        MapEntry(
          'technical_data',
          MultipartFile.fromBytes(
            techRecordBytes,
            filename: 'technical_data.json',
            contentType: MediaType('application', 'json'),
          ),
        ),
      );

      // NUEVO: usar Uint8List directamente
      if (images.isNotEmpty) {
        for (var i = 0; i < images.length; i++) {
          formData.files.add(
            MapEntry(
              'images',
              MultipartFile.fromBytes(
                images[i],
                filename: 'image_$i.webp',         // nombre con índice
                contentType: MediaType('image', 'webp'),
              ),
            ),
          );
        }
      }

      final response = await dio.post(
        '/rest/technical-control-api/v1.0/technical_record',
        data: formData,
        options: onlyError(),
      );

      final body = response.data;

      return ApiResponse(
        success: response.statusCode == 200,
        errorCode: body['error_code']?.toString(),
        message: body['message'],
        data: body['data'],
      );
    } catch (e) {
      print('Error al guardar registro: $e');
      String messageError = "Error al guardar el registro";
      if (e is DioException) {
        if (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          rethrow;
        }
        messageError = e.response?.data["message"];
      }
      return ApiResponse(
        success: false,
        errorCode: 'save_error',
        message: messageError,
      );
    }
  }

  @override
  Future<List<TechMaterial>> getTechMeterial() async {
    try {
      final response = await dio.get(
        '/rest/technical-control-api/v1.0/tech-materials',
        options: Options(
          headers: {'externalTransactionId': uuid, 'channel': 'ZENTINEL'},
        ),
      );
      final List taskJson = response.data['data'];
      return taskJson.map((json) => TechMaterial.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<AuditingSection>> getAuditingSection() async {
    final response = await dio.get(
      '/rest/technical-control-api/v1.0/auditing-sections',
      options: Options(
        headers: {'externalTransactionId': uuid, 'channel': 'ZENTINEL'},
      ),
    );
    final List sectionJson = response.data['data'];
    return sectionJson.map((json) => AuditingSection.fromJson(json)).toList();
  }
  
  @override
  Future<ApiResponse<dynamic>> saveAuditing(Map<String, dynamic> data) async {
    try {
      final List<FindingEntry> findings = data['finding_images'] as List<FindingEntry>;
      final auditorImg = data['auditor_img'] as Uint8List?;
      final responsibleImg = data['responsible_img'] as Uint8List?;
      final clientImg = data['client_img'] as Uint8List?;

      final techRecordData = Map<String, dynamic>.from(data);
      techRecordData.remove('auditor_img');
      techRecordData.remove('responsible_img');
      techRecordData.remove('client_img');
      techRecordData.remove('finding_images');

      techRecordData['channel'] = 'ZENTINEL';

      final techRecordJson = jsonEncode(techRecordData);
      final techRecordBytes = utf8.encode(techRecordJson);

      final formData = FormData();

      // Agregar logbook_out
      formData.files.add(
        MapEntry(
          'data',
          MultipartFile.fromBytes(
            techRecordBytes,
            filename: 'data.json',
            contentType: MediaType('application', 'json'),
          ),
        ),
      );

      for (final entry in findings.asMap().entries) {
        final findingIndex = entry.key;
        final finding = entry.value;

        for (final imageEntry in finding.image.asMap().entries) {
          final imageIndex = imageEntry.key;

          formData.files.add(
            MapEntry(
              'finding_${findingIndex}_$imageIndex',
              MultipartFile.fromBytes(
                imageEntry.value,
                filename: 'finding_${findingIndex}_$imageIndex.webp',
                contentType: MediaType('image', 'webp'),
              ),
            ),
          );
        }
      }

      // NUEVO: usar Uint8List directamente
      if (auditorImg != null) {
        formData.files.add(
          MapEntry(
            'auditor_img',
            MultipartFile.fromBytes(
              auditorImg,
              filename: 'auditor_img.webp',         // nombre con índice
              contentType: MediaType('image', 'webp'),
            ),
          ),
        );
      }

      if (responsibleImg != null) {
        formData.files.add(
          MapEntry(
            'responsible_img',
            MultipartFile.fromBytes(
              responsibleImg,
              filename: 'responsible_img.webp',         // nombre con índice
              contentType: MediaType('image', 'webp'),
            ),
          ),
        );
      }

      if (clientImg != null) {
        formData.files.add(
          MapEntry(
            'client_img',
            MultipartFile.fromBytes(
              clientImg,
              filename: 'client_img.webp',         // nombre con índice
              contentType: MediaType('image', 'webp'),
            ),
          ),
        );
      }

      final response = await dio.post(
        '/rest/technical-control-api/v1.0/auditing',
        data: formData,
        options: onlyError(),
      );

      final body = response.data;

      return ApiResponse(
        success: response.statusCode == 200,
        errorCode: body['error_code']?.toString(),
        message: body['message'],
        data: body['data'],
      );
    } catch (e) {
      print('Error al guardar registro: $e');
      String messageError = "Error al guardar el registro";
      if (e is DioException) {
        if (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          rethrow;
        }
        messageError = e.response?.data["message"];
      }
      return ApiResponse(
        success: false,
        errorCode: 'save_error',
        message: messageError,
      );
    }
  }

  @override
  Future<List<ClientTechnical>> getClientsTechnical() async {
    final response = await dio.get(
      '/rest/technical-control-api/v1.0/clients',
      options: Options(
        headers: {'externalTransactionId': uuid, 'channel': 'ZENTINEL'},
      ),
    );
    final List taskJson = response.data['data'];
    return taskJson.map((json) => ClientTechnical.fromJson(json)).toList();
  }

  @override
  Future<List<LocationTechnical>> getLocationTechnical(Map<String, dynamic> filters) async {
    final queryParams = <String, dynamic>{};

    if (filters['client_id'] != null) {
      queryParams['client_id'] = filters['client_id'];
    }

    final response = await dio.get(
      '/rest/technical-control-api/v1.0/location',
      options: Options(
        headers: {'externalTransactionId': uuid, 'channel': 'ZENTINEL'},
      ),
      queryParameters: queryParams,
    );
    final List taskJson = response.data['data'];
    return taskJson.map((json) => LocationTechnical.fromJson(json)).toList();
  }
  
  @override
  Future<ApiResponse<dynamic>> saveProjectTechnical(Map<String, dynamic> data) async {
    try {
      final response = await dio.post(
        '/rest/technical-control-api/v1.0/project',
        data: {
          'technical_data': data,
          'externalTransactionId': Uuid().v4(),
          'channel': 'ZENTINEL',
        },
      );

      final body = response.data;

      return ApiResponse(
        success: response.statusCode == 200,
        errorCode: body['error_code']?.toString(),
        message: body['message'],
        data: body['data'],
      );
    } catch (e) {
      print('Error al guardar registro: $e');
      String messageError = "Error al guardar el registro";
      if (e is DioException) {
        if (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          rethrow;
        }
        messageError = e.response?.data["message"];
      }
      return ApiResponse(
        success: false,
        errorCode: 'save_error',
        message: messageError,
      );
    }
  }

  /// Crea un Soporte / Asistencia en proxy-glpi-ms `POST /inspection`
  /// (multipart: `data` con el JSON, igual que la web).
  @override
  Future<ApiResponse<dynamic>> saveInspectionSupport(Map<String, dynamic> data) async {
    try {
      final formData = FormData.fromMap({
        'data': jsonEncode(data),
        'channel': 'ZENTINEL',
        'externalTransactionId': Uuid().v4(),
      });

      final response = await dio.post(
        '/rest/proxy-glpi-api/v1.0/inspection',
        data: formData,
        options: onlyError(),
      );

      final body = response.data;

      return ApiResponse(
        success: response.statusCode == 200,
        errorCode: body['error_code']?.toString(),
        message: body['message'],
        data: body['data'],
      );
    } catch (e) {
      String messageError = "Error al guardar el soporte";
      if (e is DioException) {
        if (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          rethrow;
        }
        messageError = e.response?.data?["message"] ?? messageError;
      }
      return ApiResponse(
        success: false,
        errorCode: 'save_error',
        message: messageError,
      );
    }
  }

  @override
  Future<ApiResponse<dynamic>> updateStatusProject(Map<String, dynamic> data) async {
    try {
      final idProject = data["id_project"];
      final response = await dio.patch(
        '/rest/technical-control-api/v1.0/update-status-project/$idProject',
        data: {
          'externalTransactionId': uuid, 
          'channel': 'ZENTINEL',
          'data': {
            "new_status": data["new_status"],
            "user": data["user"],
            "notification_type": data["notification_type"]
          }
        },
        options: onlyError(),
      );

      final body = response.data;

      return ApiResponse(
        success: response.statusCode == 200,
        errorCode: body['error_code']?.toString(),
        message: body['message'],
        data: body['data'],
      );
    } catch (e) {
      print('Error al guardar estado: $e');
      String messageError = "Error al guardar estado";
      if (e is DioException) {
        messageError = e.response?.data["message"];
      }
      return ApiResponse(
        success: false,
        errorCode: 'save_error',
        message: messageError,
      );
    }
  }

  @override
  Future<List<TechnicalStaff>> getTechnicalStaff() async {
    final response = await dio.get(
      '/rest/technical-control-api/v1.0/technical-staff',
      options: Options(
        headers: {'externalTransactionId': uuid, 'channel': 'ZENTINEL'},
      ),
    );
    final List techStaffJson = response.data['data'];
    return techStaffJson.map((json) => TechnicalStaff.fromJson(json)).toList();
  }

  @override
  Future<List<HistoryStatusProject>> getHistoryStatusProject(Map<String, dynamic> filters) async {
    final response = await dio.get(
      '/rest/technical-control-api/v1.0/history-status-project',
      options: Options(
        headers: {'externalTransactionId': uuid, 'channel': 'ZENTINEL'},
        
      ),
      queryParameters: {
        'id_history': filters['id_history']
      },
    );
    final List history = response.data['data'];
    return history.map((json) => HistoryStatusProject.fromJson(json)).toList();
  }

  @override
  Future<List<TechnicalRecord>> getTechnicalRecord(Map<String, dynamic> filters) async {
    final response = await dio.get(
      '/rest/technical-control-api/v1.0/technical_record',
      options: Options(
        headers: {'externalTransactionId': uuid, 'channel': 'ZENTINEL'},
        
      ),
      queryParameters: {
        'user': filters['user']
      },
    );
    final List history = response.data['data'];
    return history.map((json) => TechnicalRecord.fromJson(json)).toList();
  }

  @override
  Future<GraphTechnical> getGraphTechnical(Map<String, dynamic> filters) async {
    try {
      final response = await dio.get(
        '/rest/technical-control-api/v1.0/resume-graphs',
        options: Options(
          headers: {'externalTransactionId': uuid, 'channel': 'ZENTINEL'},
        ),
      );
      final GraphTechnical graphsJson = GraphTechnical.fromJson(response.data['data']);
      return graphsJson;
      
    } catch (e) {
      print(e);
      final GraphTechnical graphsJson = GraphTechnical.fromJson({});
      return graphsJson;
    }
  }

  @override
  Future<ApiResponse<dynamic>> patchTechnicalRecord(Map<String, dynamic> data) async {
    if (_isFieldRecord(data)) {
      return _sendFieldRecord(data, isUpdate: true);
    }
    try {
      final images = (data['images'] as List?)?.whereType<Uint8List>().toList() ?? [];
      final techRecordData = Map<String, dynamic>.from(data);
      techRecordData.remove('images');

      techRecordData['channel'] = 'ZENTINEL';

      final techRecordJson = jsonEncode(techRecordData);
      final techRecordBytes = utf8.encode(techRecordJson);

      final formData = FormData();

      // Agregar logbook_out
      formData.files.add(
        MapEntry(
          'technical_data',
          MultipartFile.fromBytes(
            techRecordBytes,
            filename: 'technical_data.json',
            contentType: MediaType('application', 'json'),
          ),
        ),
      );

      // NUEVO: usar Uint8List directamente
      if (images.isNotEmpty) {
        for (var i = 0; i < images.length; i++) {
          formData.files.add(
            MapEntry(
              'images',
              MultipartFile.fromBytes(
                images[i],
                filename: 'image_$i.webp',         // nombre con índice
                contentType: MediaType('image', 'webp'),
              ),
            ),
          );
        }
      }

      final response = await dio.patch(
        '/rest/technical-control-api/v1.0/technical_record/${data['id_record']}',
        data: formData,
        options: onlyError(),
      );

      final body = response.data;

      return ApiResponse(
        success: response.statusCode == 200,
        errorCode: body['error_code']?.toString(),
        message: body['message'],
        data: body['data'],
      );
    } catch (e) {
      print('Error al guardar registro: $e');
      String messageError = "Error al guardar el registro";
      if (e is DioException) {
        if (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          rethrow;
        }
        messageError = e.response?.data["message"];
      }
      return ApiResponse(
        success: false,
        errorCode: 'save_error',
        message: messageError,
      );
    }
  }

  @override
  Future<ApiResponse<dynamic>> saveLocationClient(Map<String, dynamic> data) async {
    try {
      final response = await dio.post(
        '/rest/technical-control-api/v1.0/location',
        data: {
          'external_transaction_id': uuid, 
          'channel': 'ZENTINEL',
          'data': data
        },
        options: onlyError(),
      );

      final body = response.data;

      return ApiResponse(
        success: response.statusCode == 200,
        errorCode: body['error_code']?.toString(),
        message: body['message'],
        data: body['data'],
      );
    } catch (e) {
      print('Error al guardar ubicación: $e');
      String messageError = "Error al guardar la ubicación";
      if (e is DioException) {
        messageError = e.response?.data["message"];
      }
      return ApiResponse(
        success: false,
        errorCode: 'save_error',
        message: messageError,
      );
    }
  }

  @override
  Future<ApiResponse<dynamic>> saveProduct(Map<String, dynamic> data) async {
    try {
      final response = await dio.post(
        '/rest/technical-control-api/v1.0/tech-materials',
        data: {
          'externalTransactionId': uuid, 
          'channel': 'ZENTINEL',
          'data': data
        },
        options: onlyError(),
      );

      final body = response.data;

      return ApiResponse(
        success: response.statusCode == 200,
        errorCode: body['error_code']?.toString(),
        message: body['message'],
        data: body['data'],
      );
    } catch (e) {
      print('Error al guardar ubicación: $e');
      String messageError = "Error al guardar la ubicación";
      if (e is DioException) {
        messageError = e.response?.data["message"];
      }
      return ApiResponse(
        success: false,
        errorCode: 'save_error',
        message: messageError,
      );
    }
  }

}