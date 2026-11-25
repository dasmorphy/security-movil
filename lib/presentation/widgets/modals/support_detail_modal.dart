import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zentinel/config/constants/permissions.dart';
import 'package:zentinel/config/utils/helper.dart';
import 'package:zentinel/domain/entities/inspection_support.dart';
import 'package:zentinel/presentation/providers/providers.dart';
import 'package:zentinel/presentation/widgets/widgets.dart';

/// Estados en los que ya no se permite agregar registros técnicos.
const _closedSupportStatuses = {'finalizado', 'cerrado', 'cancelado'};

/// Convierte un [InspectionSupport] en la cabecera que usan los formularios
/// de registro técnico y fiscalización.
TechTaskHeader supportToTaskHeader(InspectionSupport item) => TechTaskHeader(
      taskId: item.idInspection,
      inspectionId: item.idInspection,
      cliendId: item.clientId ?? 0,
      locationId: item.ubicationId ?? 0,
      client: item.clientName,
      codeTask: item.code,
      location: item.locationName,
      createdBy: item.createdBy,
      nameResponsible: item.responsibleName,
      technicalsAssignments: item.technicals,
      title: item.titleTicket,
      type: item.type,
      priority: item.priority,
      status: item.status,
    );

String _stripHtml(String? html) {
  if (html == null) return '';
  return html
      .replaceAll(RegExp(r'<br\s*/?>|</p>|</li>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\n{2,}'), '\n')
      .trim();
}

class SupportDetailModal extends ConsumerWidget {
  final InspectionSupport item;

  const SupportDetailModal({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userData = ref.watch(userSessionProvider).valueOrNull;
    if (userData == null) return const SizedBox.shrink();

    final description = _stripHtml(item.descriptionTechnical);
    // Mismas reglas que /register-technical: no se registra si el caso ya está
    // aprobado o salió de Técnica (la Asistencia en Comercial)
    final inTechnicalArea =
        item.managementArea == null || item.managementArea == 'Técnica';
    final canRegister = userData.hasPermission(Permissions.nuevoRegistroTecnico) &&
        !_closedSupportStatuses.contains(item.status.toLowerCase()) &&
        !item.approveSupport &&
        inTechnicalArea;
    final canAudit = userData.hasPermission(Permissions.nuevaFiscalizacion);

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.only(top: 30),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Detalle ${item.type.isEmpty ? 'Soporte' : item.type}',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 7),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    detailRow('Título', item.titleTicket),
                    detailRow('Código', item.code),
                    detailRow('Tipo', item.type),
                    detailRow('Tipo de caso', item.caseType ?? 'N/A'),
                    detailRow('Cliente', item.companyName ?? item.clientName),
                    detailRow('Ubicación', item.locationName),
                    detailRow('Contacto', item.contact ?? 'N/A'),
                    detailRow('Responsable', item.responsibleName ?? 'N/A'),
                    detailRow('Prioridad', item.priority ?? 'N/A'),
                    detailRow('Estado', item.status.isEmpty ? 'Sin estado' : item.status),
                    if (item.startDate != null)
                      detailRow('Fecha inicio', formatDate(item.startDate!.toLocal())),
                    if (item.endDate != null)
                      detailRow('Fecha fin', formatDate(item.endDate!.toLocal())),
                    detailRow('Fecha creación', formatDate(item.createdAt.toLocal())),
                    if (description.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: SizedBox(
                          width: double.infinity,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Descripción',
                                style: TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                description,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    if (item.technicals.isNotEmpty)
                      _BulletSection(
                        title: 'Técnicos asignados',
                        items: item.technicals
                            .map((t) => t.fullnameUser ?? t.user)
                            .toList(),
                      ),

                    if (item.documents.isNotEmpty)
                      _BulletSection(
                        title: 'Documentos',
                        items: item.documents.map((d) => d.documentName).toList(),
                      ),

                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Registros técnicos (${item.recordTechnical.length})',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 8),
                          if (item.recordTechnical.isEmpty)
                            const Text(
                              'Sin registros',
                              style: TextStyle(color: Colors.white54),
                            )
                          else
                            ...item.recordTechnical.map(
                              (record) => TechnicalRecordTile(
                                item: record,
                                // "Continuar" usa el personal asignado al caso y
                                // las mismas reglas que un registro nuevo
                                taskHeader: supportToTaskHeader(item),
                                canContinue: canRegister,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (canAudit) ...[
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color.fromARGB(188, 25, 156, 156)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => context.push(
                        '/auditing-record',
                        extra: supportToTaskHeader(item),
                      ),
                      child: const Text(
                        'Fiscalización',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  if (canRegister) const SizedBox(width: 12),
                ],
                if (canRegister)
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(188, 25, 156, 156),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => context.push(
                        '/new-task-technical',
                        extra: {
                          'taskHeader': supportToTaskHeader(item),
                          'isSupport': true,
                        },
                      ),
                      child: const Text(
                        'Registro',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _BulletSection extends StatelessWidget {
  final String title;
  final List<String> items;

  const _BulletSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          ...items.map(
            (text) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '• ',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  Expanded(
                    child: Text(
                      text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
