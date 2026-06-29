import { createClient } from 'npm:@supabase/supabase-js@2';
import { JWT } from 'npm:google-auth-library@9';
import { corsHeaders } from '../_shared/cors.ts';

interface NotificationRequest {
  driverId: string;
  tripId: string;
  title: string;
  body: string;
  data?: Record<string, string>;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
    const serviceRoleKey = Deno.env.get('SERVICE_ROLE_KEY') ?? '';
    const fcmServiceAccountJson = Deno.env.get('FCM_SERVICE_ACCOUNT_JSON') ?? '';

    if (!supabaseUrl || !serviceRoleKey) {
      return jsonResponse({ error: 'Missing server secrets' }, 500);
    }

    const authHeader = req.headers.get('Authorization') ?? '';
    if (!authHeader.startsWith('Bearer ')) {
      return jsonResponse({ error: 'Missing user authorization' }, 401);
    }

    const userJwt = authHeader.replace('Bearer ', '').trim();
    const userClient = createClient(supabaseUrl, Deno.env.get('SUPABASE_ANON_KEY') ?? '', {
      global: { headers: { Authorization: `Bearer ${userJwt}` } },
    });
    const adminClient = createClient(supabaseUrl, serviceRoleKey);

    const { data: userData, error: userError } = await userClient.auth.getUser();
    if (userError || !userData.user) {
      return jsonResponse({ error: 'Invalid user session' }, 401);
    }

    const payload = (await req.json()) as NotificationRequest;
    if (!payload?.driverId || !payload?.tripId || !payload?.title || !payload?.body) {
      return jsonResponse({ error: 'Missing required fields' }, 400);
    }

    const { data: trip, error: tripError } = await adminClient
      .from('trips')
      .select('id, customer_id, driver_id')
      .eq('id', payload.tripId)
      .single();

    if (tripError || !trip) {
      return jsonResponse({ error: 'Trip not found' }, 404);
    }

    const callerId = userData.user.id;
    const canDispatch = callerId === trip.customer_id || callerId === trip.driver_id;
    if (!canDispatch || trip.driver_id !== payload.driverId) {
      return jsonResponse({ error: 'Not allowed to dispatch this notification' }, 403);
    }

    const { data: driverProfile, error: profileError } = await adminClient
      .from('profiles')
      .select('id, fcm_token')
      .eq('id', payload.driverId)
      .single();

    if (profileError || !driverProfile) {
      return jsonResponse({ error: 'Driver profile not found' }, 404);
    }

    const token = driverProfile.fcm_token as string | null;

    await adminClient.from('notifications').insert({
      user_id: payload.driverId,
      type: 'trip',
      title: payload.title,
      body: payload.body,
      data: {
        trip_id: payload.tripId,
        ...(payload.data ?? {}),
      },
    });

    if (!token) {
      return jsonResponse({ ok: true, delivered: false, reason: 'missing_fcm_token' });
    }

    if (!fcmServiceAccountJson) {
      return jsonResponse({ ok: true, delivered: false, reason: 'missing_fcm_service_account' });
    }

    const serviceAccount = JSON.parse(fcmServiceAccountJson);
    const scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
    const jwtClient = new JWT({
      email: serviceAccount.client_email,
      key: serviceAccount.private_key,
      scopes,
    });

    const accessToken = await jwtClient.authorize();
    const projectId = serviceAccount.project_id;

    const messageData: Record<string, string> = {
      title: payload.title,
      body: payload.body,
      trip_id: payload.tripId,
      ...(payload.data ?? {}),
    };

    const fcmResponse = await fetch(`https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${accessToken.access_token}`,
      },
      body: JSON.stringify({
        message: {
          token,
          notification: {
            title: payload.title,
            body: payload.body,
          },
          data: messageData,
          android: { priority: 'HIGH' },
          apns: {
            payload: {
              aps: {
                sound: 'default',
                contentAvailable: true,
              },
            },
          },
        },
      }),
    });

    if (!fcmResponse.ok) {
      const errorBody = await fcmResponse.text();
      return jsonResponse({ ok: false, delivered: false, error: errorBody }, 502);
    }

    return jsonResponse({ ok: true, delivered: true });
  } catch (error) {
    return jsonResponse({ error: String(error) }, 500);
  }
});

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'Content-Type': 'application/json',
      ...corsHeaders,
    },
  });
}
