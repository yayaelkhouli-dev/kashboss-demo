import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/mock/mock_repositories.dart';
import '../../data/repositories.dart';
import 'client_detail_screen.dart';

class ClientsScreen extends StatelessWidget {
  const ClientsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ClientRepository>();
    final items = repo.items;
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Column(
      children: [
        if (isWide)
          _ToolBar(
            title: 'العملاء',
            count: items.length,
            onAdd: () => _openForm(context),
          ),
        Expanded(
          child: items.isEmpty
              ? EmptyState(
                  icon: Icons.business_outlined,
                  message: 'لا يوجد عملاء بعد',
                  action: FilledButton.icon(
                    onPressed: () => _openForm(context),
                    icon: const Icon(Icons.add),
                    label: const Text('إضافة عميل'),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final c = items[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => ClientDetailScreen(clientId: c.id)),
                      ),
                      child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: AppColors.bg,
                            child: Icon(Icons.business, color: AppColors.navy),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 14,
                                  children: [
                                    if (c.phone.isNotEmpty)
                                      _meta(Icons.phone_outlined, c.phone),
                                    if (c.address.isNotEmpty)
                                      _meta(Icons.location_on_outlined, c.address),
                                    _meta(Icons.event_repeat_outlined, 'مطالبة كل ${c.paymentCycleDays} يوم'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(money(c.defaultPrice),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800, color: AppColors.navy, fontSize: 15)),
                              const Text('سعر افتراضي',
                                  style: TextStyle(fontSize: 11, color: AppColors.muted)),
                            ],
                          ),
                          _RowMenu(
                            onEdit: () => _openForm(context, client: c),
                            onDelete: () => _confirmDelete(context, c),
                          ),
                          const Icon(Icons.chevron_left, color: AppColors.muted),
                        ],
                      ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.muted),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }

  void _confirmDelete(BuildContext context, Client c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف العميل'),
        content: Text('متأكد من حذف "${c.name}"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<ClientRepository>().delete(c.id);
    }
  }

  void _openForm(BuildContext context, {Client? client}) {
    showDialog(
      context: context,
      builder: (_) => ClientFormDialog(client: client),
    );
  }
}

class ClientFormDialog extends StatefulWidget {
  const ClientFormDialog({super.key, this.client});
  final Client? client;

  @override
  State<ClientFormDialog> createState() => _ClientFormDialogState();
}

class _ClientFormDialogState extends State<ClientFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.client?.name ?? '');
  late final _phone = TextEditingController(text: widget.client?.phone ?? '');
  late final _address = TextEditingController(text: widget.client?.address ?? '');
  late final _price = TextEditingController(
      text: widget.client != null ? num2(widget.client!.defaultPrice) : '');
  late final _cycle = TextEditingController(
      text: (widget.client?.paymentCycleDays ?? 15).toString());
  late final _notes = TextEditingController(text: widget.client?.notes ?? '');

  @override
  void dispose() {
    for (final c in [_name, _phone, _address, _price, _cycle, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final repo = context.read<ClientRepository>();
    final client = Client(
      id: widget.client?.id ?? newId(),
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      defaultPrice: double.tryParse(_price.text.trim().replaceAll(',', '')) ?? 0,
      paymentCycleDays: int.tryParse(_cycle.text.trim()) ?? 15,
      notes: _notes.text.trim(),
    );
    if (widget.client == null) {
      repo.add(client);
    } else {
      repo.update(client);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.client == null ? 'إضافة عميل' : 'تعديل عميل'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'اسم العميل (الشركة)'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  decoration: const InputDecoration(labelText: 'التليفون'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  decoration: const InputDecoration(labelText: 'العنوان'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _price,
                        decoration: const InputDecoration(labelText: 'السعر الافتراضي', suffixText: 'ج.م'),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _cycle,
                        decoration: const InputDecoration(labelText: 'دورة المطالبة', suffixText: 'يوم'),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notes,
                  decoration: const InputDecoration(labelText: 'ملاحظات'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }
}

// ============ عناصر مشتركة تُستخدم في صفحات القوائم ============

class _ToolBar extends StatelessWidget {
  const _ToolBar({required this.title, required this.count, required this.onAdd});
  final String title;
  final int count;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Text(title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.navy)),
          const SizedBox(width: 10),
          StatusChip('$count', color: AppColors.teal),
          const Spacer(),
          FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add, size: 18), label: const Text('إضافة')),
        ],
      ),
    );
  }
}

class _RowMenu extends StatelessWidget {
  const _RowMenu({required this.onEdit, required this.onDelete});
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, color: AppColors.muted),
      onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 18), SizedBox(width: 8), Text('تعديل')])),
        PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline, size: 18, color: AppColors.danger), SizedBox(width: 8), Text('حذف')])),
      ],
    );
  }
}

// تصدير العناصر المشتركة لباقي صفحات القوائم
class ListToolBar extends StatelessWidget {
  const ListToolBar({super.key, required this.title, required this.count, required this.onAdd});
  final String title;
  final int count;
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) => _ToolBar(title: title, count: count, onAdd: onAdd);
}

class RowMenu extends StatelessWidget {
  const RowMenu({super.key, required this.onEdit, required this.onDelete});
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) => _RowMenu(onEdit: onEdit, onDelete: onDelete);
}
