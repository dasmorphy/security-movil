import 'package:zentinel/domain/entities/task_technical.dart';
import 'package:zentinel/domain/entities/technical_record.dart';

/// Soporte / Asistencia técnica que viene de
/// `/rest/proxy-glpi-api/v1.0/inspection`.
class InspectionSupport {
  bool approveSupport;
  String? caseType;
  int? clientCompanyId;
  int? clientId;
  String clientName;
  String code;
  String? commercialStatus;
  int? commercialStatusId;
  DateTime? commitmentDate;
  String? companyName;
  String? contact;
  DateTime createdAt;
  String createdBy;
  String? descriptionTechnical;
  List<InspectionDocument> documents;
  DateTime? endDate;
  int idInspection;
  String? identity;
  String locationName;
  String? managementArea;
  String? managementStatus;
  String? nameSaleUser;
  String? nextArea;
  String? priority;
  int? projectId;
  bool? readyForProject;
  String? responsibleId;
  String? responsibleName;
  int? saleQuoteId;
  num? saleQuoteTotal;
  String? salesUser;
  DateTime? startDate;
  String status;
  int? technicalId;
  String titleTicket;
  String type;
  int? ubicationId;
  DateTime? updatedAt;
  String? updatedBy;

  /// Técnicos asignados a la inspección (`assigned_technicians`): personal
  /// habilitado para el registro técnico.
  List<TechnicalsAssignment> technicals;

  /// Registros técnicos de campo del caso (`record_technical`, guardados con
  /// `/register-technical`), más recientes primero.
  List<TechnicalRecord> recordTechnical;

  InspectionSupport({
    required this.approveSupport,
    this.caseType,
    this.clientCompanyId,
    this.clientId,
    required this.clientName,
    required this.code,
    this.commercialStatus,
    this.commercialStatusId,
    this.commitmentDate,
    this.companyName,
    this.contact,
    required this.createdAt,
    required this.createdBy,
    this.descriptionTechnical,
    this.documents = const [],
    this.endDate,
    required this.idInspection,
    this.identity,
    required this.locationName,
    this.managementArea,
    this.managementStatus,
    this.nameSaleUser,
    this.nextArea,
    this.priority,
    this.projectId,
    this.readyForProject,
    this.responsibleId,
    this.responsibleName,
    this.saleQuoteId,
    this.saleQuoteTotal,
    this.salesUser,
    this.startDate,
    required this.status,
    this.technicalId,
    required this.titleTicket,
    required this.type,
    this.ubicationId,
    this.updatedAt,
    this.updatedBy,
    this.technicals = const [],
    this.recordTechnical = const [],
  });

  static DateTime? _parseDate(dynamic value) =>
      value == null ? null : DateTime.tryParse(value.toString());

  /// Los registros no traen cliente, ubicación ni código: se completan con los
  /// del caso para reutilizar [TechnicalRecord] (detalle y "Continuar").
  static List<TechnicalRecord> _parseRecords(Map<String, dynamic> json) {
    final raw = json['record_technical'];
    if (raw is! List) return [];

    return raw
        .whereType<Map>()
        .map((record) => TechnicalRecord.fromJson({
              'client_name': json['company_name'] ?? json['client_name'],
              'client_id': json['client_id'],
              'location_id': json['ubication_id'],
              'location_name': json['location_name'],
              'name_responsible': json['responsible_name'],
              'inspection_code': json['code'],
              'type': json['type'],
              'source': TechnicalRecord.sourceRegisterTechnical,
              ...Map<String, dynamic>.from(record),
            }))
        .toList();
  }

  /// `assigned_technicians` se normaliza a [TechnicalsAssignment] para
  /// reutilizar el formulario de registro técnico.
  static List<TechnicalsAssignment> _parseTechnicals(dynamic raw) {
    if (raw is! List) return [];

    return raw
        .whereType<Map>()
        .map((item) => TechnicalsAssignment(
              fullnameUser: item['fullname']?.toString(),
              user: (item['user'] ?? '').toString(),
              userTechId: (item['id_user'] ?? '').toString(),
            ))
        .where((tech) => tech.userTechId.isNotEmpty)
        .toList();
  }

  factory InspectionSupport.fromJson(Map<String, dynamic> json) =>
      InspectionSupport(
        approveSupport: json['approve_support'] ?? false,
        caseType: json['case_type'],
        clientCompanyId: json['client_company_id'],
        clientId: json['client_id'],
        clientName: json['client_name'] ?? json['company_name'] ?? '',
        code: json['code'] ?? '',
        commercialStatus: json['commercial_status'],
        commercialStatusId: json['commercial_status_id'],
        commitmentDate: _parseDate(json['commitment_date']),
        companyName: json['company_name'],
        contact: json['contact'],
        createdAt: _parseDate(json['created_at']) ?? DateTime.now(),
        createdBy: json['created_by'] ?? '',
        descriptionTechnical: json['description_technical'],
        documents: (json['documents'] as List?)
                ?.map((x) => InspectionDocument.fromJson(x))
                .toList() ??
            [],
        endDate: _parseDate(json['end_date']),
        idInspection: json['id_inspection'],
        identity: json['identity'],
        locationName: json['location_name'] ?? '',
        managementArea: json['management_area'],
        managementStatus: json['management_status'],
        nameSaleUser: json['name_sale_user'],
        nextArea: json['next_area'],
        priority: json['priority'],
        projectId: json['project_id'],
        readyForProject: json['ready_for_project'],
        responsibleId: json['responsible_id'],
        responsibleName: json['responsible_name'],
        saleQuoteId: json['sale_quote_id'],
        saleQuoteTotal: json['sale_quote_total'],
        salesUser: json['sales_user'],
        startDate: _parseDate(json['start_date']),
        status: json['status'] ?? '',
        technicalId: json['technical_id'],
        titleTicket: (json['title_ticket'] ?? '').toString().trim(),
        type: json['type'] ?? '',
        ubicationId: json['ubication_id'],
        updatedAt: _parseDate(json['updated_at']),
        updatedBy: json['updated_by'],
        technicals: _parseTechnicals(json['assigned_technicians']),
        recordTechnical: _parseRecords(json),
      );

  Map<String, dynamic> toJson() => {
        'approve_support': approveSupport,
        'case_type': caseType,
        'client_company_id': clientCompanyId,
        'client_id': clientId,
        'client_name': clientName,
        'code': code,
        'commercial_status': commercialStatus,
        'commercial_status_id': commercialStatusId,
        'commitment_date': commitmentDate?.toIso8601String(),
        'company_name': companyName,
        'contact': contact,
        'created_at': createdAt.toIso8601String(),
        'created_by': createdBy,
        'description_technical': descriptionTechnical,
        'documents': documents.map((x) => x.toJson()).toList(),
        'end_date': endDate?.toIso8601String(),
        'id_inspection': idInspection,
        'identity': identity,
        'location_name': locationName,
        'management_area': managementArea,
        'management_status': managementStatus,
        'name_sale_user': nameSaleUser,
        'next_area': nextArea,
        'priority': priority,
        'project_id': projectId,
        'ready_for_project': readyForProject,
        'responsible_id': responsibleId,
        'responsible_name': responsibleName,
        'sale_quote_id': saleQuoteId,
        'sale_quote_total': saleQuoteTotal,
        'sales_user': salesUser,
        'start_date': startDate?.toIso8601String(),
        'status': status,
        'technical_id': technicalId,
        'title_ticket': titleTicket,
        'type': type,
        'ubication_id': ubicationId,
        'updated_at': updatedAt?.toIso8601String(),
        'updated_by': updatedBy,
        'assigned_technicians': technicals
            .map((x) => {
                  'fullname': x.fullnameUser,
                  'id_user': x.userTechId,
                  'user': x.user,
                })
            .toList(),
        'record_technical': recordTechnical.map((x) => x.toJson()).toList(),
      };
}

class InspectionDocument {
  DateTime? createdAt;
  String documentName;
  String documentPath;
  int idDocument;
  String? type;

  InspectionDocument({
    this.createdAt,
    required this.documentName,
    required this.documentPath,
    required this.idDocument,
    this.type,
  });

  factory InspectionDocument.fromJson(Map<String, dynamic> json) =>
      InspectionDocument(
        createdAt: json['created_at'] == null
            ? null
            : DateTime.tryParse(json['created_at']),
        documentName: json['document_name'] ?? '',
        documentPath: json['document_path'] ?? '',
        idDocument: json['id_document'],
        type: json['type'],
      );

  Map<String, dynamic> toJson() => {
        'created_at': createdAt?.toIso8601String(),
        'document_name': documentName,
        'document_path': documentPath,
        'id_document': idDocument,
        'type': type,
      };
}
