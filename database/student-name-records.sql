-- Incorporar nombre y apellidos del estudiante al registro de Discretamente.
-- Ejecutar este archivo UNA VEZ en Supabase > SQL Editor.
BEGIN;

ALTER TABLE public.participants
  ADD COLUMN IF NOT EXISTS student_name text;

ALTER TABLE public.game_results
  ADD COLUMN IF NOT EXISTS student_name text;

-- Los registros antiguos no contienen el nombre real; se mantienen sin inventarlo.

CREATE OR REPLACE FUNCTION public.join_game_session(
  p_session_code text,
  p_alias text,
  p_student_name text
)
RETURNS TABLE(participant_id uuid, participant_token text, participant_alias text, session_id uuid)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_session_id UUID;
    v_participant_id UUID;
    v_token TEXT;
    v_alias TEXT;
    v_student_name TEXT;
BEGIN
    v_alias := trim(p_alias);
    v_student_name := trim(p_student_name);

    IF length(v_alias) < 2 OR length(v_alias) > 24 THEN
        RAISE EXCEPTION 'El alias debe tener entre 2 y 24 caracteres';
    END IF;

    IF v_student_name IS NULL OR length(v_student_name) < 3 OR length(v_student_name) > 120 THEN
        RAISE EXCEPTION 'Introduce tu nombre y apellidos (entre 3 y 120 caracteres)';
    END IF;

    IF p_session_code IS NULL OR trim(p_session_code) = '' THEN
        RAISE EXCEPTION 'Debes introducir un código de sesión';
    END IF;

    SELECT s.id
    INTO v_session_id
    FROM public.game_sessions AS s
    WHERE upper(s.session_code) = upper(trim(p_session_code))
      AND s.status IN ('waiting', 'active')
    LIMIT 1;

    IF v_session_id IS NULL THEN
        RAISE EXCEPTION 'La sesión no existe o no admite participantes';
    END IF;

    v_token := encode(extensions.gen_random_bytes(32), 'hex');

    INSERT INTO public.participants (
        session_id, student_name, alias, access_token_hash, status, last_seen_at
    )
    VALUES (
        v_session_id, v_student_name, v_alias,
        encode(extensions.digest(v_token, 'sha256'), 'hex'),
        'connected', NOW()
    )
    RETURNING id INTO v_participant_id;

    INSERT INTO public.room_progress (participant_id, room_number, status)
    SELECT v_participant_id, n,
        CASE WHEN n = 1 THEN 'available' ELSE 'locked' END
    FROM generate_series(1, 5) AS n;

    RETURN QUERY
    SELECT v_participant_id, v_token, v_alias, v_session_id;

EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'Ese alias ya está ocupado en esta sesión';
END;
$function$;

COMMIT;
