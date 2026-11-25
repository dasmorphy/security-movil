import 'package:flutter/material.dart';
import 'package:zentinel/presentation/providers/providers.dart';
import 'package:zentinel/presentation/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NewProyectTechnicalScreen extends ConsumerStatefulWidget  {
  static const name = 'new-proyect-technical-screen';

  final bool isSupport;

  const NewProyectTechnicalScreen({super.key, required this.isSupport});

  @override
  ConsumerState<NewProyectTechnicalScreen> createState() => _NewProyectTechnicalScreenState();
}

class _NewProyectTechnicalScreenState extends ConsumerState<NewProyectTechnicalScreen> {
  @override
  void initState() {
    super.initState();
  }
  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: HeaderOptionsProfile(headerTxt: widget.isSupport ? "Nuevo soporte / asistencia" : 'Registro de proyecto'),
      ),
      resizeToAvoidBottomInset: true,
      backgroundColor: const Color.fromARGB(255, 23, 24, 28),
      body: SafeArea(
        top: false,
        // bottom: false,
        child: 
          NewProjectTechnical(
            isSupport: widget.isSupport,
            onSubmit: (data) async {
              final notifier = ref.read(technicalRecordProvider.notifier);
              // El soporte / asistencia se crea en proxy-glpi-ms /inspection
              return widget.isSupport
                  ? await notifier.saveInspectionSupport(data)
                  : await notifier.saveProjectTechnical(data);
            },
          ),
            
      ),
    );
  }
}
