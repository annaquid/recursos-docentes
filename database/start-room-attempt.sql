-- Registrar el primer instante en que un participante abre una sala.
-- Ejecutar UNA VEZ en Supabase > SQL Editor.
-- El inicio se conserva aunque el estudiante vuelva a entrar en la misma sala.
-- La columna debe existir antes de crear/ejecutar la función.
ALTER TABLE public.room_progress
  ADD COLUMN IF NOT EXISTS started_at timestamptz;

CREATE OR REPLACE FUNCTION public.start_room_attempt(
  p_participant_id uuid,
  p_token text,
  p_room_number integer
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_p public.participants%ROWTYPE;
  v_r public.room_progress%ROWTYPE;
BEGIN
  SELECT * INTO v_p
  FROM public.participants
  WHERE id = p_participant_id
    AND access_token_hash = encode(extensions.digest(p_token, 'sha256'), 'hex');

  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'message', 'Acceso no válido.');
  END IF;

  IF p_room_number < 1 OR p_room_number > 10 THEN
    RETURN jsonb_build_object('ok', false, 'message', 'Sala no válida.');
  END IF;

  SELECT * INTO v_r
  FROM public.room_progress
  WHERE participant_id = p_participant_id
    AND room_number = p_room_number
  FOR UPDATE;

  IF NOT FOUND OR v_r.status = 'locked' THEN
    RETURN jsonb_build_object('ok', false, 'message', 'La sala todavía está bloqueada.');
  END IF;

  IF v_r.status = 'completed' THEN
    RETURN jsonb_build_object('ok', true, 'already_completed', true);
  END IF;

  UPDATE public.room_progress
  SET started_at = COALESCE(started_at, now()),
      status = CASE WHEN status = 'available' THEN 'in_progress' ELSE status END,
      updated_at = now()
  WHERE participant_id = p_participant_id
    AND room_number = p_room_number;

  RETURN jsonb_build_object('ok', true);
END;
$$;

REVOKE ALL ON FUNCTION public.start_room_attempt(uuid, text, integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.start_room_attempt(uuid, text, integer) TO anon, authenticated;
