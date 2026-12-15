import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/hamsat_supabase.dart';
import 'package:hamsat_flutter/l10n/app_localizations.dart';

class SafetyFeedbackScreen extends StatefulWidget {
  const SafetyFeedbackScreen({super.key});
  @override
  State<SafetyFeedbackScreen> createState() => _SafetyFeedbackScreenState();
}

class _SafetyFeedbackScreenState extends State<SafetyFeedbackScreen> {
  final _client = HamsatSupabase.client;
  final _target = TextEditingController();
  final _details = TextEditingController();
  String _kind = 'feedback';
  String _reason = 'other';
  bool _busy = false;

  @override
  void dispose() {
    _target.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final details = _details.text.trim();
    if (details.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppLocalizations.of(context)!.safetyDetailsRequired)),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      if (_kind == 'feedback') {
        final feedbackType = _reason == 'suggestion'
            ? 'اقتراح'
            : (_reason == 'technical' ? 'مشكلة تقنية' : 'شكوى');
        await _client.rpc(
          'submit_user_feedback',
          params: {'p_type': feedbackType, 'p_body': details},
        );
      } else if (_kind == 'user') {
        final raw = _target.text.trim().toUpperCase().replaceFirst(
          RegExp(r'^HAMSAT-?'),
          '',
        );
        final publicId = int.tryParse(raw);
        if (publicId == null || publicId < 1)
          throw const AuthException(AppLocalizations.of(context)!.safetyInvalidMemberId);
        await _client.rpc(
          'report_user',
          params: {
            'p_target_public_id': publicId,
            'p_reason': _reason,
            'p_details': details,
          },
        );
      } else {
        final raw = _target.text.trim().toUpperCase().replaceFirst(
          RegExp(r'^ROOM-?'),
          '',
        );
        final publicId = int.tryParse(raw);
        if (publicId == null || publicId < 1)
          throw const AuthException(AppLocalizations.of(context)!.safetyInvalidRoomId);
        final room = await _client
            .from('rooms')
            .select('id')
            .eq('public_id', publicId)
            .maybeSingle();
        if (room == null) throw const AuthException(AppLocalizations.of(context)!.safetyRoomNotFound);
        await _client.rpc(
          'report_room',
          params: {
            'p_room_id': room['id'],
            'p_reason': _reason,
            'p_details': details,
          },
        );
      }
      if (!mounted) return;
      _target.clear();
      _details.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppLocalizations.of(context)!.safetySubmitted),
        ),
      );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context)!.safetyTitle)),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          AppLocalizations.of(context)!.safetyHeading,
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          AppLocalizations.of(context)!.safetyIntro,
          style: TextStyle(color: Colors.white60),
        ),
        const SizedBox(height: 18),
        DropdownButtonFormField<String>(
          initialValue: _kind,
          decoration: InputDecoration(labelText: AppLocalizations.of(context)!.safetyRequestType),
          items: const [
            DropdownMenuItem(
              value: 'feedback',
              child: Text(AppLocalizations.of(context)!.safetyFeedbackOption),
            ),
            DropdownMenuItem(value: 'user', child: Text(AppLocalizations.of(context)!.safetyMemberReportOption)),
            DropdownMenuItem(value: 'room', child: Text(AppLocalizations.of(context)!.safetyRoomReportOption)),
          ],
          onChanged: _busy
              ? null
              : (v) => setState(() {
                  _kind = v ?? 'feedback';
                  _target.clear();
                }),
        ),
        if (_kind != 'feedback') ...[
          const SizedBox(height: 12),
          TextField(
            controller: _target,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              labelText: _kind == 'user' ? AppLocalizations.of(context)!.safetyMemberId : AppLocalizations.of(context)!.safetyRoomNumber,
              hintText: _kind == 'user' ? 'HAMSAT-000123' : 'ROOM-000123',
            ),
          ),
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _reason,
          decoration: InputDecoration(labelText: AppLocalizations.of(context)!.categoryLabel),
          items: const [
            DropdownMenuItem(value: 'other', child: Text(AppLocalizations.of(context)!.otherReason)),
            DropdownMenuItem(
              value: 'harassment',
              child: Text(AppLocalizations.of(context)!.abuseOrHarassment),
            ),
            DropdownMenuItem(
              value: 'spam',
              child: Text(AppLocalizations.of(context)!.spamOrFraud),
            ),
            DropdownMenuItem(
              value: 'inappropriate',
              child: Text(AppLocalizations.of(context)!.inappropriateContent),
            ),
            DropdownMenuItem(value: 'technical', child: Text(AppLocalizations.of(context)!.safetyTechnicalIssue)),
            DropdownMenuItem(value: 'suggestion', child: Text(AppLocalizations.of(context)!.safetySuggestion)),
          ],
          onChanged: _busy
              ? null
              : (v) => setState(() => _reason = v ?? 'other'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _details,
          maxLines: 5,
          maxLength: 1000,
          decoration: const InputDecoration(
            labelText: AppLocalizations.of(context)!.additionalDetails,
            hintText: AppLocalizations.of(context)!.safetyDetailsHint,
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(AppLocalizations.of(context)!.sendAction),
        ),
      ],
    ),
  );
}
