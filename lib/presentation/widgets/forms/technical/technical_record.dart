import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import 'package:zentinel/domain/entities/api_response.dart';
import 'package:zentinel/domain/entities/technical_record.dart';
import 'package:zentinel/presentation/widgets/widgets.dart';
import 'package:zentinel/presentation/providers/providers.dart';
import 'package:zentinel/service/pending_request_service.dart';

class TechnicalRecordForm extends ConsumerStatefulWidget {
  final Future<ApiResponse> Function(Map<String, dynamic>) onSubmit;
  final TechTaskHeader taskData;
  final TechnicalRecord? taskIncompleted;
  final bool isSupport;

  const TechnicalRecordForm({
    super.key,
    required this.taskData,
    required this.onSubmit,
    this.taskIncompleted,
    this.isSupport = false,
  });

  @override
  ConsumerState<TechnicalRecordForm> createState() => _TechnicalRecordState();
}

class _TechnicalRecordState extends ConsumerState<TechnicalRecordForm> {
  final _formKey = GlobalKey<FormState>();
  bool isLoading = false;
  bool imagesMinError = false;
  bool imagesMaxError = false;
  bool _isInitializing = true;
  bool showImage = true;
  bool isPickingImage = false;

  String _vehicle = '0';
  final FocusNode _vehicleFocus = FocusNode();

  final _quantityCtrl = TextEditingController();
  final _providerCtrl = TextEditingController();
  final _observationsCtrl = TextEditingController();
  final _nameVisitCtrl = TextEditingController();
  final _reasonVisitCtrl = TextEditingController();

  List<Uint8List?> _selectedImages = [];
  List<String> selectedUsers = <String>[];

  final FocusNode _truckLicenseFocus = FocusNode();
  final FocusNode _reasonVisitFocus = FocusNode();
  final FocusNode _quantityFocus = FocusNode();
  final FocusNode _dniFocus = FocusNode();
  final FocusNode _materialEntryFocus = FocusNode();
  final FocusNode _observationsFocus = FocusNode();
  final FocusNode _personChargeFocus = FocusNode();

  final vehicle = [
    {'id': '1', 'name': 'No aplica'},
    {'id': '2', 'name': 'GTW-8534'},
    {'id': '3', 'name': 'GTW-8533'},
    {'id': '4', 'name': 'GTA-9251'},
    {'id': '5', 'name': 'GSW-7476'},
    {'id': '6', 'name': 'GST-6597'},
  ];

  /// ids (`user_tech_id`) de los técnicos asignados a la tarea.
  List<String> get _assignedUserIds =>
      widget.taskData.technicalsAssignments
          ?.map((assignment) => assignment.userTechId)
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList() ??
      [];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final assignedIds = _assignedUserIds;
      await Future.wait([
        // ref.read(getTechMaterial.notifier).load(),
        if (assignedIds.isNotEmpty)
          ref.read(getUsers.notifier).load(filters: {'users': assignedIds}),
      ]);

      if (!mounted) return;

      if (widget.taskIncompleted != null) {
        _loadPreloadedData(widget.taskIncompleted!);
      }

      if (!mounted) return;

      setState(() {
        _isInitializing = false;
      });
    });
  }

  @override
  void dispose() {
    _clearCntrl();
    super.dispose();
  }

  void _loadPreloadedData(TechnicalRecord data) {
    if (!mounted) return;

    if (data.images.isNotEmpty) {
      setState(() => showImage = false);
    }

    final vehicleFound = vehicle
        .where((item) => item['name'] == data.vehicle)
        .firstOrNull;

    setState(() {
      _observationsCtrl.text = data.resume;
      _vehicle = vehicleFound?['name'] ?? '0';
      selectedUsers =
          data.technicalStaff
              ?.map((staff) => staff.userTechId)
              .whereType<String>()
              .where((id) => id.isNotEmpty)
              .toList() ??
          [];
    });

    if (data.materials != null) {
      materialsAdded.addAll(
        data.materials!.map(
          (material) => {
            'uid': const Uuid().v4(),
            'id_equipment': material.idEquipment,
            'name': material.material,
            'quantity': material.quantity ?? 0,
          },
        ),
      );
    }
  }

  dynamic getMaterials() {
    return materialsAdded
        .map(
          (p) => {"id_equipment": p['id_equipment'], "quantity": p['quantity']},
        )
        .toList();
  }

  void _clearCntrl() {
    _selectedImages = [];
    _formKey.currentState?.reset();
    _dniFocus.dispose();
    _quantityCtrl.dispose();
    _providerCtrl.dispose();
    _reasonVisitCtrl.dispose();
    _nameVisitCtrl.dispose();
    _observationsCtrl.dispose();
    _quantityFocus.dispose();
    _personChargeFocus.dispose();
    _materialEntryFocus.dispose();
    _truckLicenseFocus.dispose();
    _reasonVisitFocus.dispose();
    _vehicleFocus.dispose();
    // _observationsFocus.dispose();
    _vehicle = '0';
    imagesMinError = false;
    imagesMaxError = false;
    showImage = true;
  }

  bool _isFormCompleted() {
    // final imagesValid = widget.taskIncompleted != null && widget.taskIncompleted!.images.isNotEmpty
    //     ? true
    //     : _selectedImages.length >= 6 && _selectedImages.length <= 10;

    return _vehicle != '0' &&
        selectedUsers.isNotEmpty;
        // && materialsAdded.isNotEmpty;
        // &&
        // imagesValid;
  }

  Future<void> _savePendingTechnical(Map<String, dynamic> data) {
    if (widget.taskIncompleted != null) {
      return savePendingUpdateTech(data);
    }
    return savePendingRegisterTech(data);
  }

  void _submit() async {
    if (isLoading) return;
    setState(() => isLoading = true);
    setState(() {
      imagesMinError = false;
      imagesMaxError = false;
    });

    FocusScope.of(context).unfocus();

    if (getMaterials().isNotEmpty && getMaterials().any((material) => material['id_equipment'] == 0)) {
      GlobalLoadingBottomSheet.show(
          status: OverlayStatus.error,
          message: 'Debe seleccionar un equipo válido para cada material agregado.',
          autoDismiss: const Duration(seconds: 3),
        );
      setState(() => isLoading = false);
      return;
    }

    // if (_selectedImages.isNotEmpty && _selectedImages.length < 6) {
    //   setState(() {
    //     imagesMinError = true;
    //     isLoading = false;
    //   });
    //   return;
    // }

    if (_selectedImages.length > 10) {
      setState(() {
        imagesMaxError = true;
        isLoading = false;
      });
      return;
    }

    final authState = ref.watch(userSessionProvider);

    //Usuario no cargado o sesión inválida
    if (!authState.hasValue || authState.value == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesión no válida. Vuelva a iniciar sesión'),
        ),
      );
      setState(() => isLoading = false);
      return;
    }

    final userData = authState.value!;

    // Construir los datos del formulario
    final data = {
      "external_transaction_id": Uuid().v4(),
      "resume": _observationsCtrl.text.trim(),
      "client_id": widget.taskData.cliendId,
      "location_id": widget.taskData.locationId,
      "task_id": widget.taskData.isInspection ? null : widget.taskData.taskId,
      if (widget.taskData.isInspection)
        "inspection_id": widget.taskData.inspectionId,
      "vehicle": _vehicle == '0' ? null : _vehicle,
      "technical_staff": selectedUsers,
      "user": userData.user,
      "status": _isFormCompleted() ? 'Completado' : 'Incompleto',
      "materials": getMaterials(),
      "images": _selectedImages
          .whereType<Uint8List>()
          .toList(), // Lista de Uint8List directo, sin base64
    };

    print(data);

    if (widget.taskIncompleted != null) {
      if (widget.taskIncompleted!.isFieldRecord) {
        data['id_management_technical'] = widget.taskIncompleted!.idManagementTechnical;
      } else {
        data['id_record'] = widget.taskIncompleted!.idRecord;
      }
    }

    // Verificar conexión a internet
    final internetAvailable = await hasInternet();

    if (!internetAvailable) {
      // 🔴 SIN INTERNET: Guardar localmente
      print('❌ Sin conexión, guardando localmente...');
      data['created_at'] = DateTime.now().toString();
      await _savePendingTechnical(data);

      if (mounted) {
        context.pop();
        GlobalLoadingBottomSheet.show(
          status: OverlayStatus.error,
          message:
              'Sin conexión. Tu información se guardará localmente y se enviará automáticamente cuando recuperes conexión.',
          autoDismiss: const Duration(seconds: 3),
        );
      }
      setState(() => isLoading = false);
      return;
    }

    GlobalLoadingBottomSheet.show(
      status: OverlayStatus.loading,
      message: "Guardando registro...",
    );

    try {
      final response = await widget.onSubmit.call(data);

      if (!mounted) return;

      setState(() => isLoading = false);

      if (Navigator.canPop(context)) {
        context.pop();
      }

      if (response.success) {
        GlobalLoadingBottomSheet.show(
          status: OverlayStatus.success,
          message: "Registro guardado exitosamente",
          autoDismiss: const Duration(seconds: 2),
        );
        if (widget.taskData.isInspection) {
          ref
              .read(getInspectionSupport.notifier)
              .load(filters: {'technical': userData.idUser});
        } else {
          ref
              .read(getTaskTechnical.notifier)
              .load(filters: 
                {
                  'support': widget.isSupport,
                  if (userData.role == 'tecnico')
                    'tech_assignments': userData.idUser,
                }
              );
        }
      } else {
        await _savePendingTechnical(data);
        GlobalLoadingBottomSheet.show(
          status: OverlayStatus.error,
          message:
              'Error: ${response.message ?? 'No se pudo guardar el registro.'}\n'
              'La información se guardó localmente y se enviará automáticamente cuando sea posible.',
          autoDismiss: const Duration(seconds: 3),
        );
      }
    } catch (e) {
      await _savePendingTechnical(data);
      GlobalLoadingBottomSheet.show(
        status: OverlayStatus.error,
        message:
            'Error al enviar el formulario. La información se guardará localmente y se enviará automáticamente.',
        autoDismiss: const Duration(seconds: 3),
      );
    }
  }

  List<Map<String, dynamic>> materialsAdded = [];

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(userSessionProvider);
    final theme = Theme.of(context);
    // final materials = ref.watch(getTechMaterial);
    final assignedIds = _assignedUserIds;
    final techUsers = ref
        .watch(getUsers)
        .where((user) => assignedIds.contains(user.idUser))
        .toList();

    //Usuario no cargado o sesión inválida
    if (!authState.hasValue || authState.value == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesión no válida. Vuelva a iniciar sesión'),
        ),
      );
    }

    // final staffCharge = ref.watch(getStaffCharge);
    final messageValidatorEmpty = 'Este campo es obligatorio';
    final fieldFill = const Color.fromARGB(255, 20, 21, 23);
    final borderRadius = BorderRadius.circular(8.0);

    InputDecoration styleDecoration() => InputDecoration(
      filled: true,
      fillColor: fieldFill,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      border: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: Colors.white12),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: Color.fromARGB(190, 58, 199, 199)),
      ),
    );

    if (_isInitializing) {
      return Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Align(
              alignment: Alignment.center,
              child: SizedBox(
                width: 280,
                child: Text(
                  'Cargando formulario...',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  softWrap: true,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      color: const Color.fromARGB(255, 23, 24, 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(bottom: 16),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(
              top: 12,
              bottom: 20,
              left: 16,
              right: 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RecordTechnicalHeader(taskData: widget.taskData),
                const SizedBox(height: 10),
                CommentaryReception(
                  controller: _observationsCtrl,
                  focusNode: _observationsFocus,
                  label: 'RESUMEN DEL TRABAJO',
                  onChanged: (value) {
                    setState(() {
                      _observationsCtrl.text = value;
                    });
                  },
                ),

                const SizedBox(height: 12),
                CustomFieldLabelRequired(txtLabel: 'Personal'),
                GlowMultiSelectFormField<String>(
                  values: selectedUsers,
                  items: techUsers.map((user) => MultiSelectItem<String>(
                          value: user.idUser,
                          label: user.attributes['fullname'] ?? '',
                        )).toList(),
                  onChanged: (values) {
                    setState(() => selectedUsers = values);
                  },
                  decoration: const InputDecoration(
                    labelText: "Equipo técnico",
                  ),
                  validator: (values) {
                    // if (values == null || values.isEmpty) {
                    //   return 'Seleccione al menos un elemento';
                    // }
                    return null;
                  },
                ),

                const SizedBox(height: 12),
                CustomFieldLabelRequired(txtLabel: 'Vehículo'),
                GlowDropdownFormField2<String>(
                  value: _vehicle,
                  focusNode: _vehicleFocus,
                  decoration: styleDecoration(),
                  items: [
                    DropdownMenuItem(
                      enabled: false,
                      value: '0',
                      child: Text(
                        'Seleccione una opción',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    ...vehicle.map(
                      (c) => DropdownMenuItem(
                        value: c['name'],
                        child: Text(
                          c['name']!,
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _vehicle = v);
                    }
                  },
                  validator: (v) {
                    // if (v == '0' || v == null || v.trim().isEmpty) {
                    //   return messageValidatorEmpty;
                    // }
                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // CustomFieldLabelRequired(
                //   txtLabel: 'Equipos',
                //   isRequired: false,
                // ),

                // if (materialsAdded.isNotEmpty)
                //   ...materialsAdded.asMap().entries.map((entry) {
                //     final index = entry.key;
                //     final item = entry.value;

                //     return TeamsItem(
                //       key: ValueKey(item['uid']),
                //       selectedMaterial: item['id_equipment'],
                //       quantity: item['quantity'],
                //       onDeleteMaterial: () {
                //         setState(() {
                //           materialsAdded.removeAt(index);
                //         });
                //       },
                //       onMaterialChanged: (v) {
                //         final material = materials.firstWhere(
                //           (e) => e.idEquipment == v,
                //         );

                //         materialsAdded[index]['id_equipment'] = v;
                //         materialsAdded[index]['name'] = material.product;
                //       },

                //       onQuantityChanged: (v) {
                //         setState(() {
                //           materialsAdded[index]['quantity'] = v;
                //         });
                //       },

                //       onRemove: () {
                //         setState(() {
                //           materialsAdded.removeAt(index);
                //         });
                //       },

                //       materials: materials,
                //     );
                //   }),

                // if (materialsAdded.length < materials.length) ...[
                //   GestureDetector(
                //     onTap: () {
                //       setState(() {
                //         materialsAdded.add({
                //           'uid': const Uuid().v4(),
                //           'id_equipment': 0,
                //           'name': '',
                //           'quantity': 1,
                //         });
                //       });
                //     },
                //     child: Container(
                //       width: double.infinity,
                //       padding: const EdgeInsets.symmetric(vertical: 14),
                //       child: Row(
                //         mainAxisAlignment: MainAxisAlignment.start,
                //         children: [
                //           Icon(
                //             Icons.add_rounded,
                //             color: kTextSecondary,
                //             size: 18,
                //           ),
                //           SizedBox(width: 2),
                //           Text(
                //             "Añadir equipo",
                //             style: Theme.of(context).textTheme.titleMedium
                //                 ?.copyWith(
                //                   color: const Color.fromARGB(
                //                     255,
                //                     137,
                //                     172,
                //                     255,
                //                   ),
                //                   fontSize: 12,
                //                   fontWeight: FontWeight.w600,
                //                 ),
                //           ),
                //         ],
                //       ),
                //     ),
                //   ),
                // ],

                const SizedBox(height: 18),

                if (showImage) ...[
                  CameraImagePicker(
                    // minImages: 6,
                    maxImages: 10,
                    isPickingImage: isPickingImage,
                    onPickingChanged: (value) {
                      setState(() {
                        isPickingImage = value;
                      });
                    },
                    onImagesChanged: (images) {
                      print("imagenes seleccionadas ${images.length}");
                      _selectedImages = images;
                    },
                  ),

                  const SizedBox(height: 26),

                  if (imagesMinError || imagesMaxError)
                    SizedBox(
                      width: double.infinity,
                      child: Text(
                        imagesMinError
                            ? 'Debe subir mínimo 6 imagenes'
                            : 'Debe subir máximo 10 imagenes',
                        style: TextStyle(
                          color: Color.fromARGB(255, 185, 28, 16),
                        ),
                      ),
                    ),
                ],

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          context.pop();
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text(
                          'Cancelar',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: (isLoading || isPickingImage)
                            ? null
                            : _submit,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          backgroundColor: const Color.fromARGB(
                            189,
                            7,
                            213,
                            213,
                          ),
                          disabledBackgroundColor: const Color.fromARGB(
                            120,
                            7,
                            213,
                            213,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isLoading) ...[
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            const Text(
                              'Guardar',
                              style: TextStyle(
                                fontSize: 15,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
