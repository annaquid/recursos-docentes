-- Actualiza el acceso para solicitar solo nombre y apellidos, sin alias.
-- Ejecutar en Supabase > SQL Editor después de la migración student-name-records.sql.
CREATE OR REPLACE FUNCTION public.join_game_session(
  p_session_code text,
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
    v_student_name TEXT;
    v_alias TEXT;
BEGIN
    v_student_name := trim(p_student_name);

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

    -- El nombre completo también identifica al participante en el panel.
    v_alias := v_student_name;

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
END;
$function$;

-- Permisos de ejecución de la función RPC.
REVOKE ALL ON FUNCTION public.join_game_session(text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.join_game_session(text,text) TO anon, authenticated;
