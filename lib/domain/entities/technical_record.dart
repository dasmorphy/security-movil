/// Registro técnico. [source] indica de dónde viene:
/// - `technical_record`: registro de un proyecto ("Registros recientes",
///   technical-control-ms GET /technical_record), identificado por [idRecord].
/// - `register_technical`: registro de campo de un Soporte / Asistencia
///   (`record_technical` de proxy-glpi-ms GET /inspection; se guarda con
///   `/register-technical`), identificado por [idManagementTechnical].
class TechnicalRecord {
  static const sourceTechnicalRecord = 'technical_record';
  static const sourceRegisterTechnical = 'register_technical';

  String source;
  int? idManagementTechnical;
  /// Código del registro de campo (`code_management`).
  String? codeManagement;
  int? inspectionId;
  String? inspectionCode;
  String? type;
  String? approvalStatus;
  String clientName;
  int clientId;
  DateTime createdAt;
  String createdBy;
  int? idRecord;
  int locationId;
  String locationName;
  String? nameResponsible;
  List<Material>? materials;
  String resume;
  String status;
  /// Código del proyecto, o de la inspección en los registros de campo.
  String taskCode;
  int? taskId;
  List<TechnicalStaffRecord>? technicalStaff;
  DateTime updatedAt;
  String updatedBy;
  List<String> images;
  dynamic vehicle;

  bool get isFieldRecord => source == sourceRegisterTechnical;

  TechnicalRecord({
    this.source = sourceTechnicalRecord,
    this.idManagementTechnical,
    this.codeManagement,
    this.inspectionId,
    this.inspectionCode,
    this.type,
    this.approvalStatus,
    required this.clientName,
    required this.clientId,
    required this.createdAt,
    required this.createdBy,
    this.idRecord,
    required this.locationId,
    required this.locationName,
    this.nameResponsible,
    this.materials,
    required this.resume,
    required this.status,
    required this.taskCode,
    this.taskId,
    this.technicalStaff,
    required this.updatedAt,
    required this.updatedBy,
    required this.vehicle,
    required this.images,
  });

  factory TechnicalRecord.fromJson(Map<String, dynamic> json) =>
    TechnicalRecord(
      source: json["source"] ?? sourceTechnicalRecord,
      idManagementTechnical: json["id_management_technical"],
      codeManagement: json["code_management"],
      inspectionId: json["inspection_id"],
      inspectionCode: json["inspection_code"],
      type: json["type"],
      approvalStatus: json["approval_status"],
      // Rutas relativas a TECHNICAL_BASE_URL; se asegura la "/" inicial
      images: List<String>.from(
        (json["images"] ?? []).map((x) => x.toString().startsWith('/') ? x : '/$x'),
      ),
      clientName: json["client_name"] ?? '',
      clientId: json["client_id"] ?? 0,
      createdAt: DateTime.tryParse(json["created_at"]?.toString() ?? '') ?? DateTime.now(),
      createdBy: json["created_by"] ?? '',
      idRecord: json["id_record"],
      locationId: json["location_id"] ?? 0,
      locationName: json["location_name"] ?? '',
      nameResponsible: json["name_responsible"],
      materials: json["materials"] == null
          ? []
          : List<Material>.from(
              json["materials"]!.map((x) => Material.fromJson(x)),
            ),
      resume: json["resume"] ?? '',
      status: json["status"] ?? '',
      taskCode: json["task_code"] ?? json["inspection_code"] ?? '',
      taskId: json["task_id"],
      technicalStaff: json["technical_staff"] == null
          ? []
          : List<TechnicalStaffRecord>.from(
              json["technical_staff"]!.map((x) => TechnicalStaffRecord.fromJson(x)),
            ),
      updatedAt: DateTime.tryParse(json["updated_at"]?.toString() ?? '') ??
          DateTime.tryParse(json["created_at"]?.toString() ?? '') ??
          DateTime.now(),
      updatedBy: json["updated_by"] ?? '',
      vehicle: json["vehicle"],
    );

  Map<String, dynamic> toJson() => {
    "source": source,
    "id_management_technical": idManagementTechnical,
    "code_management": codeManagement,
    "inspection_id": inspectionId,
    "inspection_code": inspectionCode,
    "type": type,
    "approval_status": approvalStatus,
    "images": List<dynamic>.from(images.map((x) => x)),
    "client_name": clientName,
    "client_id": clientId,
    "created_at": createdAt.toIso8601String(),
    "created_by": createdBy,
    "id_record": idRecord,
    "location_id": locationId,
    "location_name": locationName,
    "name_responsible": nameResponsible,
    "materials": materials == null
        ? []
        : List<dynamic>.from(materials!.map((x) => x.toJson())),
    "resume": resume,
    "status": status,
    "task_code": taskCode,
    "task_id": taskId,
    "technical_staff": technicalStaff == null
        ? []
        : List<dynamic>.from(technicalStaff!.map((x) => x.toJson())),
    "updated_at": updatedAt.toIso8601String(),
    "updated_by": updatedBy,
    "vehicle": vehicle,
  };
}

class Material {
  int? idMaterialRecord;
  int? idEquipment;
  String? material;
  int? quantity;

  Material({this.idEquipment, this.material, this.quantity, this.idMaterialRecord});

  factory Material.fromJson(Map<String, dynamic> json) => Material(
    // id_material en los registros de campo (material_tech_ticket)
    idMaterialRecord: json["id_material_record"] ?? json["id_material"],
    idEquipment: json["id_equipment"],
    material: json["material"],
    quantity: json["quantity"],
  );

  Map<String, dynamic> toJson() => {
    "id_material_record": idMaterialRecord,
    "id_equipment": idEquipment,
    "material": material,
    "quantity": quantity,
  };
}

class TechnicalStaffRecord {
  String? name;
  String? userTechId;
  String? user;

  TechnicalStaffRecord({this.name, this.userTechId, this.user});

  factory TechnicalStaffRecord.fromJson(Map<String, dynamic> json) =>
    TechnicalStaffRecord(
      name: json["name"],
      userTechId: json["user_tech_id"],
      user: json["user"],
    );

  Map<String, dynamic> toJson() => {
    "name": name,
    "user_tech_id": userTechId,
    "user": user,
  };
}
