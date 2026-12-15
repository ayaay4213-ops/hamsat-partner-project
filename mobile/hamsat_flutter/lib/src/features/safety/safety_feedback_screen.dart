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
    final l = AppLocalizations.of(context)!;
    final details = _details.text.trim();
    if (details.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.safetyDetailsRequired)),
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
        if (publicId == null || publicId < 1) {
          throw AuthException(l.safetyInvalidMemberId);
        }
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
        if (publicId == null || publicId < 1) {
          throw AuthException(l.safetyInvalidRoomId);
        }
        final room = await _client
            .from('rooms')
            .select('id')
            .eq('public_id', publicId)
            .maybeSingle();
        if (room == null) throw AuthException(l.safetyRoomNotFound);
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
        SnackBar(content: Text(l.safetySubmitted)),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.safetyTitle)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            l.safetyHeading,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(l.safetyIntro, style: const TextStyle(color: Colors.white60)),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: _kind,
            decoration: InputDecoration(labelText: l.safetyRequestType),
            items: [
              DropdownMenuItem(
                value: 'feedback',
                child: Text(l.safetyFeedbackOption),
              ),
              DropdownMenuItem(
                value: 'user',
                child: Text(l.safetyMemberReportOption),
              ),
              DropdownMenuItem(
                value: 'room',
                child: Text(l.safetyRoomReportOption),
              ),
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
                labelText: _kind == 'user'
                    ? l.safetyMemberId
                    : l.safetyRoomNumber,
                hintText: _kind == 'user' ? 'HAMSAT-000123' : 'ROOM-000123',
              ),
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _reason,
            decoration: InputDecoration(labelText: l.categoryLabel),
            items: [
              DropdownMenuItem(
                value: 'other',
                child: Text(l.otherReason),
              ),
              DropdownMenuItem(
                value: 'harassment',
                child: Text(l.abuseOrHarassment),
              ),
              DropdownMenuItem(
                value: 'spam',
                child: Text(l.spamOrFraud),
              ),
              DropdownMenuItem(
                value: 'inappropriate',
                child: Text(l.inappropriateContent),
              ),
              DropdownMenuItem(
                value: 'technical',
                child: Text(l.safetyTechnicalIssue),
              ),
              DropdownMenuItem(
                value: 'suggestion',
                child: Text(l.safetySuggestion),
              ),
            ],
            onChanged: _busy
                ? null
                : (v) => setState(() => _reason = v ?? 'other'),
          ),
          const SizedBox(height:  12),
          TextField(
            controller: _details,
            maxLines: 5,
            maxLength: 1000,
            decoration: InputDecoration(
              labelText: l.additionalDetails,
              hintText: l.safetyDetailsHint,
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
                : Text(l.sendAction),
          ),
        ],
      ),
    );
  }
}
