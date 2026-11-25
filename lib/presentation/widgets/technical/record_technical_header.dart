import 'package:flutter/material.dart';
import 'package:zentinel/domain/entities/task_technical.dart';


class TechTaskHeader {
  final int cliendId;
  final int locationId;
  final int taskId;
  final String client;
  final String? nameResponsible;
  final String codeTask;
  final String location;
  final String createdBy;
  List<TechnicalsAssignment>? technicalsAssignments;

  /// Datos propios de soportes / asistencias (GLPI). Si [inspectionId] es
  /// distinto de null el registro corresponde a una inspección y no a un
  /// proyecto.
  final int? inspectionId;
  final String? title;
  final String? type;
  final String? priority;
  final String? status;

  bool get isInspection => inspectionId != null;

  TechTaskHeader({
    required this.client,
    required this.codeTask,
    required this.location,
    required this.createdBy, 
    required this.cliendId, 
    required this.locationId, 
    required this.taskId, 
    this.nameResponsible,
    this.technicalsAssignments,
    this.inspectionId,
    this.title,
    this.type,
    this.priority,
    this.status,
  });
}

class RecordTechnicalHeader extends StatelessWidget {
  final TechTaskHeader taskData;


  const RecordTechnicalHeader({
    super.key,
    required this.taskData
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 30, 30, 35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color.fromARGB(255, 75, 83, 83),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (taskData.isInspection) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    taskData.codeTask,
                    style: const TextStyle(
                      color: Color.fromARGB(255, 150, 150, 150),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                if ((taskData.type ?? '').isNotEmpty)
                  _Badge(
                    text: taskData.type!,
                    color: const Color.fromARGB(255, 76, 195, 233),
                  ),
                if ((taskData.priority ?? '').isNotEmpty) ...[
                  const SizedBox(width: 6),
                  _Badge(
                    text: taskData.priority!,
                    color: _priorityColor(taskData.priority!),
                  ),
                ],
              ],
            ),
            if ((taskData.title ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                taskData.title!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CLIENTE',
                    style: TextStyle(
                      color: Color.fromARGB(255, 150, 150, 150),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    taskData.client,
                    style: const TextStyle(
                      color: Color.fromARGB(255, 76, 195, 233),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
                ),
              ),
              // Container(
              //   padding: const EdgeInsets.symmetric(
              //     horizontal: 12,
              //     vertical: 6,
              //   ),
              //   decoration: BoxDecoration(
              //     color: getStatusColorEntryAccess(taskData.status).withOpacity(0.2),
              //     borderRadius: BorderRadius.circular(20),
              //   ),
              //   child: Text(
              //     taskData.status,
              //     style: TextStyle(
              //       color: getStatusColorEntryAccess(taskData.status),
              //       fontSize: 12,
              //       fontWeight: FontWeight.bold,
              //       letterSpacing: 0.5,
              //     ),
              //   ),
              // ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _InfoColumn(
                  label: 'UBICACIÓN',
                  value: taskData.location,
                  icon: Icons.location_on,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _InfoColumn(
                  label: 'RESPONSABLE',
                  value: taskData.nameResponsible ?? 'N/A',
                  icon: Icons.person,
                ),
              ),
            ],
          ),
          if (taskData.isInspection && (taskData.status ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            _InfoColumn(
              label: 'ESTADO',
              value: taskData.status!,
              icon: Icons.flag_outlined,
            ),
          ],
        ],
      ),
    );
  }

  Color _priorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'alta':
      case 'urgente':
        return const Color.fromARGB(255, 239, 98, 98);
      case 'media':
        return const Color.fromARGB(255, 240, 180, 70);
      default:
        return const Color.fromARGB(255, 110, 200, 140);
    }
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;

  const _Badge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _InfoColumn extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _InfoColumn({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              color: const Color.fromARGB(255, 150, 150, 150),
              size: 14,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color.fromARGB(255, 150, 150, 150),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
