import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zentinel/domain/entities/api_response.dart';
import 'package:zentinel/presentation/providers/providers.dart';
import 'package:zentinel/presentation/widgets/widgets.dart';

class NewProjectTechnical extends ConsumerStatefulWidget {
  final bool isSupport;
  final Future<ApiResponse<dynamic>> Function(Map<String, dynamic>) onSubmit;
  const NewProjectTechnical({super.key, required this.onSubmit, required this.isSupport});

  @override
  ConsumerState<NewProjectTechnical> createState() => _NewProjectTechnicalState();
}

class _NewProjectTechnicalState extends ConsumerState<NewProjectTechnical> {
  final _formKey = GlobalKey<FormState>();

  bool isLoading = false;
  int _clientSelection = 0;
  int _locationSelection = 0;
  List<dynamic> selectedUsers = <dynamic>[];

  // Solo Soporte / Asistencia (POST /inspection)
  static const _supportTypes = ['Soporte', 'Asistencia'];
  static const _priorities = ['Urgente', 'Alta', 'Media', 'Baja'];
  String? _type;
  String? _priority;
  String? _responsibleId;
  DateTime? _startDate;
  DateTime? _endDate;
  final _startDateCtrl = TextEditingController();
  final _endDateCtrl = TextEditingController();
  final FocusNode _startDateFocus = FocusNode();
  final FocusNode _endDateFocus = FocusNode();

  final _observationsCtrl = TextEditingController();
  final _namesCtrl = TextEditingController();

  final FocusNode _observationsFocus = FocusNode();
  final FocusNode _namesFocus = FocusNode();
  final FocusNode _clientSelectionFocus = FocusNode();
  final FocusNode _locationSelectionFocus = FocusNode();
  final FocusNode _clientFocus = FocusNode();

  InputDecoration styleDecoration() => InputDecoration(
    filled: true,
    fillColor: const Color.fromARGB(255, 20, 21, 23),
    contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8.0),
      borderSide: BorderSide(color: Colors.white12),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8.0),
      borderSide: BorderSide(color: Color.fromARGB(190, 58, 199, 199)),
    ),
  );



  @override
  void initState() {
    ref.read(getClientsTechnical.notifier).load();
    ref.read(getUsers.notifier).load(
      filters:{
        "roles": ["tecnico"]
      }
    );
    if (widget.isSupport) {
      ref.read(getResponsibleUsers.notifier).load(
        filters: {
          "roles": ["jefe_tecnico", "tecnico", "coordinador_tecnico"]
        }
      );
    }
    super.initState();
  }

  @override
  void dispose() {
    _observationsCtrl.dispose();
    _namesCtrl.dispose();
    _startDateCtrl.dispose();
    _endDateCtrl.dispose();
    _startDateFocus.dispose();
    _endDateFocus.dispose();
    _locationSelectionFocus.dispose();
    _clientSelectionFocus.dispose();
    _clientFocus.dispose();
    _locationSelection = 0;
    _clientSelection = 0;
    super.dispose();
  }

  void _submit() async {
    if (isLoading) return;
    setState(() => isLoading = true);

    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() => isLoading = false);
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

    if (widget.isSupport) {
      await _submitSupport(userData);
      return;
    }

    final data = {
      "user": userData.user,
      "location_id": _locationSelection,
      "name": _namesCtrl.text.trim(),
      "description": _observationsCtrl.text.trim(),
      "is_support": widget.isSupport,
      "assigned_technicians": selectedUsers
    };

    GlobalLoadingBottomSheet.show(
      status: OverlayStatus.loading, 
      message: "Guardando registro..."
    );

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
        autoDismiss: const Duration(seconds: 2)
      );
      // ref.read(getHistoryDispatch.notifier).load();
    } else {
      GlobalLoadingBottomSheet.show(
        status: OverlayStatus.error,
        message: 'Error: ${response.message ?? 'Error al guardar el registro. Intente nuevamente.'}',
        autoDismiss: const Duration(seconds: 3),
      );
    }
  }

  /// Soporte / Asistencia: se crea en proxy-glpi-ms POST /inspection.
  Future<void> _submitSupport(dynamic userData) async {
    final clients = ref.read(getClientsTechnical);
    final locations = ref.read(getLocationTechnical);
    final responsibles = ref.read(getResponsibleUsers);

    final client = clients.where((c) => c.idClient == _clientSelection).firstOrNull;
    final location = locations.where((l) => l.idLocation == _locationSelection).firstOrNull;
    final responsible = responsibles.where((u) => u.idUser == _responsibleId).firstOrNull;

    // Fechas como la web: el día local a medianoche, en ISO UTC
    final data = {
      "type": _type,
      "priority": _priority,
      "title_ticket": _namesCtrl.text.trim(),
      "client_id": _clientSelection,
      "client_name": client?.name,
      "ubication_id": _locationSelection,
      "ubication_name": location?.name,
      "responsible_id": _responsibleId,
      "responsible_name": responsible?.attributes["fullname"],
      "assigned_technicians": selectedUsers,
      "start_date": _startDate!.toUtc().toIso8601String(),
      "end_date": _endDate!.toUtc().toIso8601String(),
      "user": userData.user,
    };

    GlobalLoadingBottomSheet.show(
      status: OverlayStatus.loading,
      message: "Guardando registro..."
    );

    final response = await widget.onSubmit.call(data);
    if (!mounted) return;
    setState(() => isLoading = false);

    if (Navigator.canPop(context)) {
      context.pop();
    }

    if (response.success) {
      GlobalLoadingBottomSheet.show(
        status: OverlayStatus.success,
        message: "$_type registrado exitosamente",
        autoDismiss: const Duration(seconds: 2)
      );
      ref.read(getInspectionSupport.notifier).load(
        filters: {'technical': userData.idUser},
      );
    } else {
      GlobalLoadingBottomSheet.show(
        status: OverlayStatus.error,
        message: 'Error: ${response.message ?? 'Error al guardar el registro. Intente nuevamente.'}',
        autoDismiss: const Duration(seconds: 3),
      );
    }
  }

  String _formatDay(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = (isStart ? _startDate : _endDate) ?? _startDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null) return;
    final day = DateTime(picked.year, picked.month, picked.day);
    setState(() {
      if (isStart) {
        _startDate = day;
        _startDateCtrl.text = _formatDay(day);
      } else {
        _endDate = day;
        _endDateCtrl.text = _formatDay(day);
      }
    });
  }

  Widget _dropdown({
    required String? value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) =>
      DropdownButtonFormField<String>(
        value: value,
        dropdownColor: const Color.fromARGB(255, 20, 21, 23),
        decoration: styleDecoration(),
        hint: const Text('Seleccione una opción', style: TextStyle(color: Colors.white54)),
        items: options
            .map((option) => DropdownMenuItem(
                  value: option,
                  child: Text(option, style: const TextStyle(color: Colors.white)),
                ))
            .toList(),
        onChanged: onChanged,
        validator: (v) => v == null ? messageValidatorEmpty : null,
      );

  void _clearCntrl() {
    _formKey.currentState?.reset();
    _namesCtrl.clear();
    _observationsCtrl.clear();
    _namesCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(userSessionProvider);
    final clientTech = ref.watch(getClientsTechnical);
    final locationTech = ref.watch(getLocationTechnical);
    final usersTechnical = ref.watch(getUsers);
    final responsibleUsers = ref.watch(getResponsibleUsers);

    //Usuario no cargado o sesión inválida
    if (!authState.hasValue || authState.value == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesión no válida. Vuelva a iniciar sesión'),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  if (widget.isSupport) ...[
                    const SizedBox(height: 12),
                    CustomFieldLabelRequired(txtLabel: 'Tipo'),
                    _dropdown(
                      value: _type,
                      options: _supportTypes,
                      onChanged: (v) => setState(() => _type = v),
                    ),
                    const SizedBox(height: 12),
                    CustomFieldLabelRequired(txtLabel: 'Prioridad'),
                    _dropdown(
                      value: _priority,
                      options: _priorities,
                      onChanged: (v) => setState(() => _priority = v),
                    ),
                  ],

                  const SizedBox(height: 12),
                  CustomFieldLabelRequired(txtLabel: 'Cliente'),
                  GlowDropdownFormField2<int>(
                    value: _clientSelection,
                    focusNode: _clientFocus,
                    decoration: styleDecoration(),
                    items: [
                      DropdownMenuItem(
                        enabled: false,
                        value: 0,
                        child: Text(
                          'Seleccione una opción',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                      ...clientTech.map(
                        (c) => DropdownMenuItem(
                          value: c.idClient,
                          child: Text(
                            c.name,
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _clientSelection = v;
                          _locationSelection = 0;
                        });
                        ref.read(getLocationTechnical.notifier).load(
                          filters:{
                            "client_id": v,
                          }
                        );
                      }
                    },
                    validator: (v) {
                      if (v == 0 || v == null) {
                        return messageValidatorEmpty;
                      }
                      return null;
                    },
                  ),


                  const SizedBox(height: 12),
                  CustomFieldLabelRequired(txtLabel: 'Ubicación'),
                  GlowDropdownFormField2<int>(
                    value: _locationSelection,
                    focusNode: _locationSelectionFocus,
                    decoration: styleDecoration(),
                    items: [
                      DropdownMenuItem(
                        enabled: false,
                        value: 0,
                        child: Text(
                          'Seleccione una opción',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                      ...locationTech.map(
                        (c) => DropdownMenuItem(
                          value: c.idLocation,
                          child: Text(
                            c.name,
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => _locationSelection = v);
                      }
                    },
                    validator: (v) {
                      if (v == 0 || v == null ) {
                        return messageValidatorEmpty;
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 10),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      alignment: Alignment.centerLeft,
                    ),
                    onPressed: () => context.push('/new-location'),
                    child: const Text(
                      '¿Nueva ubicación?',
                      style: TextStyle(
                        color: Color.fromARGB(255, 14, 170, 170),
                        fontWeight: FontWeight.w700
                      ),
                    ),
                  ),

                  if (widget.isSupport) ...[
                    const SizedBox(height: 18),
                    CustomFieldLabelRequired(txtLabel: 'Responsable'),
                    DropdownButtonFormField<String>(
                      value: _responsibleId,
                      isExpanded: true,
                      dropdownColor: const Color.fromARGB(255, 20, 21, 23),
                      decoration: styleDecoration(),
                      hint: const Text('Seleccione una opción', style: TextStyle(color: Colors.white54)),
                      items: responsibleUsers
                          .map((user) => DropdownMenuItem<String>(
                                value: user.idUser,
                                child: Text(
                                  user.attributes["fullname"] ?? user.user,
                                  style: const TextStyle(color: Colors.white),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _responsibleId = v),
                      validator: (v) => v == null ? messageValidatorEmpty : null,
                    ),
                  ],

                  const SizedBox(height: 18),
                  CustomFieldLabelRequired(txtLabel: 'Equipo Técnicos'),
                  GlowMultiSelectFormField<dynamic>(
                    values: selectedUsers,
                    items: usersTechnical.map((user) => MultiSelectItem<dynamic>(
                      value: user.idUser,
                      label: user.attributes["fullname"],
                    )).toList(),
                    onChanged: (values) {
                      setState(() => selectedUsers = values);
                    },
                    decoration: const InputDecoration(
                      labelText: "Tecnicos asignados",
                    ),
                    validator: (values) {
                      if (values == null || values.isEmpty) {
                        return 'Seleccione al menos un elemento';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 12),
                  CustomFieldLabelRequired(txtLabel: widget.isSupport ? 'Título' : 'Nombres del proyecto'),
                  GlowTextFormField(
                    controller: _namesCtrl,
                    focusNode: _namesFocus,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return messageValidatorEmpty;
                      }
                      return null;
                    },
                  ),
                  if (widget.isSupport) ...[
                    const SizedBox(height: 12),
                    CustomFieldLabelRequired(txtLabel: 'Fecha inicio'),
                    GlowTextFormField(
                      controller: _startDateCtrl,
                      focusNode: _startDateFocus,
                      hint: 'dd/mm/aaaa',
                      readOnly: true,
                      onTap: () => _pickDate(isStart: true),
                      suffixIcon: const Icon(Icons.calendar_today, color: Colors.white54, size: 18),
                      validator: (_) => _startDate == null ? messageValidatorEmpty : null,
                    ),
                    const SizedBox(height: 12),
                    CustomFieldLabelRequired(txtLabel: 'Fecha fin'),
                    GlowTextFormField(
                      controller: _endDateCtrl,
                      focusNode: _endDateFocus,
                      hint: 'dd/mm/aaaa',
                      readOnly: true,
                      onTap: () => _pickDate(isStart: false),
                      suffixIcon: const Icon(Icons.calendar_today, color: Colors.white54, size: 18),
                      validator: (_) {
                        if (_endDate == null) return messageValidatorEmpty;
                        if (_startDate != null && _endDate!.isBefore(_startDate!)) {
                          return 'La fecha fin no puede ser anterior a la fecha inicio';
                        }
                        return null;
                      },
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    CustomFieldLabelRequired(
                      txtLabel: 'Descripción',
                      isRequired: false,
                    ),
                    GlowTextFormField(
                      hint: "Agrega algun detalle adicional (opcional)",
                      controller: _observationsCtrl,
                      focusNode: _observationsFocus,
                      validator: (v) {
                        return null;
                      },
                    ),
                  ],

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            _clearCntrl();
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
                          onPressed: isLoading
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
      ],
    );
  }
}