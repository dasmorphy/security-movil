import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:zentinel/config/utils/helper.dart';
import 'package:zentinel/presentation/providers/providers.dart';
import 'package:zentinel/presentation/widgets/widgets.dart';

/// Lista de soportes / asistencias (GLPI) del técnico en sesión.
class SupportListScreen extends ConsumerStatefulWidget {
  static const name = 'support-list-screen';

  const SupportListScreen({super.key});

  @override
  ConsumerState<SupportListScreen> createState() => _SupportListScreenState();
}

class _SupportListScreenState extends ConsumerState<SupportListScreen> {
  String searchText = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final userData = ref.read(userSessionProvider).valueOrNull;
    if (userData == null) return;

    if (mounted) setState(() => _isLoading = true);

    try {
      await ref
          .read(getInspectionSupport.notifier)
          .load(filters: {'technical': userData.idUser});
    } catch (e) {
      debugPrint('Error loading supports: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo actualizar la lista. Intente nuevamente.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final supports = ref.watch(getInspectionSupport);
    final text = searchText.toLowerCase();
    final filtered = supports.where((item) {
      return item.titleTicket.toLowerCase().contains(text) ||
          item.code.toLowerCase().contains(text) ||
          item.clientName.toLowerCase().contains(text) ||
          item.locationName.toLowerCase().contains(text);
    }).toList();

    const secondary = Color.fromARGB(255, 180, 180, 180);

    return Scaffold(
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(60),
        child: HeaderOptionsProfile(headerTxt: 'Soportes / Asistencias'),
      ),
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color.fromARGB(255, 23, 24, 28),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              SearchBarWidget(
                onChanged: (value) => setState(() => searchText = value),
              ),
              const SizedBox(height: 30),
              Expanded(
                child: _isLoading
                    ? Skeletonizer(
                        enabled: true,
                        enableSwitchAnimation: true,
                        child: ListView.builder(
                          itemCount: 5,
                          itemBuilder: (_, _) => _buildSkeletonCard(),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: filtered.isEmpty
                            ? ListView(
                                children: const [
                                  SizedBox(height: 120),
                                  Center(
                                    child: Text(
                                      'No hay registros',
                                      style: TextStyle(color: Colors.white54),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  final item = filtered[index];

                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 4,
                                    ),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => ModalHelper.open(
                                        context,
                                        child: SupportDetailModal(item: item),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.titleTicket,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodyMedium
                                                        ?.copyWith(
                                                          color: Colors.white,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '${item.code} · ${item.type}',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(color: secondary),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    item.clientName,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(color: secondary),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    formatDate(item.createdAt),
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(color: secondary),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Chip(
                                              side: BorderSide.none,
                                              label: Text(item.approveSupport ? 'Aprobado' : 'Pendiente'),
                                              backgroundColor:
                                                  item.approveSupport 
                                                  ? const Color.fromARGB(255, 18, 54, 42) 
                                                  : const Color.fromARGB(255, 61, 43, 14),
                                              padding: EdgeInsets.zero,
                                              labelStyle: TextStyle(
                                                color: 
                                                  item.approveSupport 
                                                  ? const Color.fromARGB(255, 105, 246, 184) 
                                                  : const Color.fromARGB(255, 248, 172, 70),
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkeletonCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 14, width: 180, color: Colors.white24),
                const SizedBox(height: 8),
                Container(height: 12, width: 110, color: Colors.white24),
                const SizedBox(height: 8),
                Container(height: 12, width: 90, color: Colors.white24),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Container(
            height: 28,
            width: 78,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ],
      ),
    );
  }
}
