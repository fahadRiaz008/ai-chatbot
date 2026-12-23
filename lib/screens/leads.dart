import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';

/// Leads dashboard: every interested visitor in one list.
/// The real lead always lands on the owner's WhatsApp first
/// (widget handoff); this page is the follow-up copy — search,
/// status, WhatsApp button per lead, CSV export.
class LeadsScreen extends StatefulWidget {
  const LeadsScreen({super.key, required this.store});
  final ChatbotStore store;
  @override
  State<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState extends State<LeadsScreen> {
  String _q = '';
  LeadStatus? _filter;

  String _csv(List<Lead> leads) {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final rows = [
      'Name,Contact,Interest,Status,Source,Date,Note',
      for (final l in leads)
        [l.name, l.contact, l.interest, l.status.label, l.source,
         l.createdAt.toIso8601String(), l.note].map(esc).join(','),
    ];
    return rows.join('\n');
  }

  Future<void> _addLead() async {
    final name = TextEditingController();
    final contact = TextEditingController();
    final interest = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add lead'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
          TextField(controller: contact, decoration: const InputDecoration(labelText: 'Phone / WhatsApp')),
          TextField(controller: interest, decoration: const InputDecoration(labelText: 'Interested in')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add')),
        ],
      ),
    );
    if (ok == true) {
      widget.store.addLead(
        businessId: widget.store.activeBusiness.id,
        name: name.text, contact: contact.text,
        interest: interest.text.isEmpty ? 'General' : interest.text,
        source: 'Added manually',
      );
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.store.activeBusiness;
    final leads = widget.store.searchLeads(b.id, query: _q, status: _filter);
    final stats = widget.store.leadStatsFor(b.id);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 96, 18, 90),
      children: [
        Text('Leads', style: AppColors.display(size: 24, color: AppColors.ink)),
        const SizedBox(height: 6),
        const Text(
          'Interested visitors in one place. The real lead reaches your '
          'WhatsApp first — this list is your follow-up copy. Leads added '
          'here are saved in this browser; connect a lead endpoint in the '
          'widget code to collect website leads automatically.',
          style: TextStyle(height: 1.4),
        ),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _stat('Total', stats.total),
          _stat('New', stats.newCount),
          _stat('Contacted', stats.contacted),
          _stat('Qualified', stats.qualified),
          _stat('Closed', stats.closed),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: const InputDecoration(
                hintText: 'Search name, number, interest…',
                prefixIcon: Icon(Icons.search_rounded),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: _addLead,
            icon: const Icon(Icons.person_add_rounded),
            label: const Text('Add lead'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: leads.isEmpty
                ? null
                : () async {
                    await Clipboard.setData(ClipboardData(text: _csv(leads)));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('CSV copied — paste it into Excel / Sheets')));
                    }
                  },
            icon: const Icon(Icons.download_rounded),
            label: const Text('Export CSV'),
          ),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 7, children: [
          ChoiceChip(
            label: const Text('All'),
            selected: _filter == null,
            onSelected: (_) => setState(() => _filter = null),
          ),
          for (final st in LeadStatus.values)
            ChoiceChip(
              label: Text(st.label),
              selected: _filter == st,
              onSelected: (_) => setState(() => _filter = st),
            ),
        ]),
        const SizedBox(height: 14),
        if (leads.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Text(
                'No leads yet. When a visitor leaves their name and number '
                'in your website bot, the lead arrives on your WhatsApp — '
                'add it here to track follow-up, or connect a lead endpoint '
                'for automatic collection.',
                style: TextStyle(height: 1.45),
              ),
            ),
          ),
        for (final l in leads)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.emeraldDeep,
                child: Text(l.name.isEmpty ? '?' : l.name[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white)),
              ),
              title: Text('${l.name} · ${l.contact}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                  '${l.interest} · ${l.source} · ${l.createdAt.day}/${l.createdAt.month}/${l.createdAt.year}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Chip(label: Text(l.status.label)),
                IconButton(
                  tooltip: 'Chat on WhatsApp',
                  icon: const Icon(Icons.chat_rounded, color: Color(0xFF128C4B)),
                  onPressed: () async {
                    final num = ChatbotStore.normalizeWhatsapp(l.contact);
                    final url = 'https://wa.me/$num';
                    await Clipboard.setData(ClipboardData(text: url));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('WhatsApp link copied: $url')));
                    }
                  },
                ),
                if (l.status.next != null)
                  IconButton(
                    tooltip: 'Mark ${l.status.next!.label}',
                    icon: const Icon(Icons.arrow_circle_right_rounded),
                    onPressed: () {
                      widget.store.advanceLead(l.id);
                      setState(() {});
                    },
                  ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () {
                    widget.store.deleteLead(l.id);
                    setState(() {});
                  },
                ),
              ]),
            ),
          ),
      ],
    );
  }

  Widget _stat(String label, int value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.emeraldDeep,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text('$label: $value',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      );
}
