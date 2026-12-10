import { createClient } from "npm:@supabase/supabase-js@2.95.0";
import { RoomServiceClient } from "npm:livekit-server-sdk@2.19.2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};
function json(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), { status, headers: corsHeaders });
}


async function removeUserFromLiveKitRooms(service: any, userId: string) {
  const { data: memberships, error: membershipError } = await service
    .from("room_members").select("room_id").eq("user_id", userId);
  if (membershipError) {
    console.error("Could not load room memberships for moderation", membershipError);
    return { ok: false, rooms_processed: 0, warning: "تعذّر قراءة عضويات الغرف؛ قد يبقى العضو داخل الصوت." };
  }

  const roomIds: string[] = [...new Set<string>((memberships || []).map((row: { room_id: string }) => row.room_id))];
  if (!roomIds.length) return { ok: true, rooms_processed: 0 };

  const livekitUrl = Deno.env.get("LIVEKIT_URL") || "";
  const livekitApiKey = Deno.env.get("LIVEKIT_API_KEY") || "";
  const livekitApiSecret = Deno.env.get("LIVEKIT_API_SECRET") || "";
  if (!livekitUrl || !livekitApiKey || !livekitApiSecret || !/^wss:\/\//i.test(livekitUrl)) {
    return { ok: false, rooms_processed: 0, warning: "إعدادات خادم الصوت غير مكتملة؛ قد يبقى العضو متصلاً صوتياً حتى انتهاء الاتصال." };
  }

  const roomService = new RoomServiceClient(livekitUrl.replace(/^wss:/i, "https:"), livekitApiKey, livekitApiSecret);
  const livekitFailures: string[] = [];
  const databaseFailures: string[] = [];
  let processed = 0;

  for (const roomId of roomIds) {
    // Attempt LiveKit removal independently. A transient LiveKit API error must
    // not prevent stale seats/memberships from being cleaned from Postgres.
    try {
      const participants = await roomService.listParticipants(roomId);
      if (participants.some((participant) => participant.identity === userId)) {
        await roomService.removeParticipant(roomId, userId);
      }
    } catch (error) {
      console.error("LiveKit participant removal failed during moderation", roomId, error);
      livekitFailures.push(roomId);
    }

    let databaseRoomClean = true;
    const { error: seatError } = await service.from("room_seats").delete()
      .eq("room_id", roomId).eq("user_id", userId);
    if (seatError) {
      databaseRoomClean = false;
      console.error("Could not release moderated user's room seat", roomId, seatError);
    }

    const { error: memberError } = await service.from("room_members").delete()
      .eq("room_id", roomId).eq("user_id", userId);
    if (memberError) {
      databaseRoomClean = false;
      console.error("Could not remove moderated user's room membership", roomId, memberError);
    }

    const { error: muteError } = await service.from("room_participant_mutes").delete()
      .eq("room_id", roomId).eq("user_id", userId);
    if (muteError) {
      databaseRoomClean = false;
      console.error("Could not clear moderated user's room mute state", roomId, muteError);
    }

    if (databaseRoomClean) processed++;
    else databaseFailures.push(roomId);
  }

  const failedRooms = [...new Set([...livekitFailures, ...databaseFailures])];
  if (failedRooms.length) {
    const warning = livekitFailures.length && databaseFailures.length
      ? "تعذّر إخراج الصوت من بعض الغرف وتنظيف بعض سجلات العضوية. راجعي الغرف المتأثرة فوراً."
      : livekitFailures.length
        ? "نُظّفت سجلات المقاعد والعضوية، لكن تعذّر تأكيد إخراج الصوت من بعض الغرف. راجعي الاتصالات الصوتية فوراً."
        : "تعذّر تنظيف بعض سجلات المقاعد أو العضوية. راجعي الغرف المتأثرة.";
    return {
      ok: false,
      rooms_processed: processed,
      failed_rooms: failedRooms.length,
      livekit_failed_rooms: livekitFailures.length,
      database_failed_rooms: databaseFailures.length,
      warning,
    };
  }
  return { ok: true, rooms_processed: processed, livekit_failed_rooms: 0, database_failed_rooms: 0 };
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { error: "الطريقة غير مسموحة." });

  const supabaseUrl = Deno.env.get("SUPABASE_URL") || "";
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") || Deno.env.get("SUPABASE_PUBLISHABLE_KEY") || "";
  if (!supabaseUrl || !serviceKey || !anonKey) return json(503, { error: "خدمة إدارة الحسابات غير مهيأة على الخادم." });

  const authorization = req.headers.get("Authorization") || "";
  const token = authorization.startsWith("Bearer ") ? authorization.slice(7) : "";
  if (!token) return json(401, { error: "سجّلي الدخول أولاً." });

  let body: { user_id?: unknown; banned?: unknown; reason?: unknown; action?: unknown };
  try { body = await req.json(); } catch { return json(400, { error: "بيانات الطلب غير صالحة." }); }
  const userId = typeof body.user_id === "string" ? body.user_id : "";
  const banned = body.banned === true;
  const action = body.action === 'kick' ? 'kick' : 'moderate';
  const reason = typeof body.reason === "string" ? body.reason.trim().slice(0, 300) : "";
  const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
  if (!uuid.test(userId)) return json(400, { error: "معرّف العضو غير صالح." });

  const caller = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: "Bearer " + token } },
  });
  const { data: authData, error: authError } = await caller.auth.getUser(token);
  if (authError || !authData.user) return json(401, { error: "انتهت جلسة الدخول." });
  const [{ data: isAdmin, error: adminError }, { data: staffRole, error: staffError }] = await Promise.all([
    caller.rpc("is_admin"),
    caller.from("staff_roles").select("permissions,active").eq("user_id", authData.user.id).maybeSingle(),
  ]);
  if (adminError || staffError) return json(500, { error: "تعذّر التحقق من صلاحية إدارة الحسابات." });
  const canBan = isAdmin === true || (staffRole?.active === true && Array.isArray(staffRole.permissions) && staffRole.permissions.includes("user_ban"));
  if (action === "kick" && isAdmin !== true) return json(403, { error: "إنهاء الجلسات متاح للسوبر أدمن فقط." });
  if (action !== "kick" && !canBan) return json(403, { error: "تحتاج هذه العملية إلى صلاحية حظر المستخدمين وفك الحظر." });
  if (authData.user.id === userId) return json(400, { error: "لا يمكنك حظر حسابك." });

  const service = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
  const { data: target, error: targetError } = await service.from("profiles").select("id,role").eq("id", userId).maybeSingle();
  if (targetError) return json(500, { error: "تعذّر العثور على الحساب." });
  if (!target) return json(404, { error: "الحساب غير موجود." });
  if (target.role === "admin") return json(403, { error: "لا يمكن حظر حساب إداري." });

  if (action === "kick") {
    const { data: revokedSessions, error: kickError } = await service.rpc("admin_revoke_user_sessions", { p_user_id: userId });
    if (kickError) {
      console.error("Could not revoke target user sessions", kickError);
      return json(502, { error: "تعذّر إنهاء جلسات العضو. تأكدي من تطبيق ترحيل حماية الجلسات أولاً." });
    }
    const livekitCleanup = await removeUserFromLiveKitRooms(service, userId);
    const { error: auditError } = await service.from("staff_audit_log").insert({
      staff_user_id: authData.user.id,
      action: "user_session_kicked",
      target_type: "user",
      target_id: userId,
      reason: reason || "إنهاء جلسة العضو من لوحة الإدارة",
      metadata: { source: "admin-user-moderate", revoked_sessions: revokedSessions, livekit_cleanup: livekitCleanup },
    });
    if (auditError) return json(500, { error: "تم إنهاء الجلسة لكن تعذّر حفظ سجل التدقيق: " + auditError.message });
    return json(200, { success: true, user_id: userId, kicked: true, revoked_sessions: revokedSessions, livekit_cleanup: livekitCleanup, warning: livekitCleanup.ok ? undefined : livekitCleanup.warning });
  }

  const { error: authBanError } = await service.auth.admin.updateUserById(userId, {
    ban_duration: banned ? "876000h" : "none",
  });
  if (authBanError) return json(502, { error: "تعذّر تحديث حالة تسجيل الدخول: " + authBanError.message });
  let revokedSessions = 0;
  if (banned) {
    const { data, error: revokeError } = await service.rpc("admin_revoke_user_sessions", { p_user_id: userId });
    if (revokeError) {
      console.error("Could not revoke banned user's sessions", revokeError);
      return json(502, { error: "تم تحديث الحظر لكن تعذّر إنهاء جلسات الحساب. تأكدي من تطبيق ترحيل حماية الجلسات." });
    }
    revokedSessions = Number(data) || 0;
  }

  const { error: profileError } = await service.from("profiles").update({
    is_banned: banned,
    banned_at: banned ? new Date().toISOString() : null,
    ban_reason: banned ? (reason || "مخالفة إرشادات المجتمع") : null,
  }).eq("id", userId);
  if (profileError) return json(502, { error: "تم تحديث تسجيل الدخول لكن تعذّر تحديث سجل العضو: " + profileError.message });

  const livekitCleanup = banned
    ? await removeUserFromLiveKitRooms(service, userId)
    : { ok: true, rooms_processed: 0 };

  const { error: auditError } = await service.from("staff_audit_log").insert({
    staff_user_id: authData.user.id,
    action: banned ? "user_banned" : "user_unbanned",
    target_type: "user",
    target_id: userId,
    reason: banned ? (reason || "مخالفة إرشادات المجتمع") : (reason || "رفع الحظر من لوحة الإدارة"),
    metadata: { banned, auth_sessions_revoked: banned, revoked_sessions: revokedSessions, source: "admin-user-moderate", livekit_cleanup: livekitCleanup },
  });
  if (auditError) return json(500, { error: "تم تحديث حالة الحساب لكن تعذّر حفظ سجل التدقيق: " + auditError.message });

  return json(200, { success: true, user_id: userId, banned, revoked_sessions: revokedSessions, livekit_cleanup: livekitCleanup, warning: livekitCleanup.ok ? undefined : livekitCleanup.warning });
});
