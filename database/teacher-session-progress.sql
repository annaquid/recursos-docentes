-- Seguimiento de participantes para el panel docente de Discretamente.
-- Ejecutar este archivo completo en Supabase > SQL Editor.
-- Solo devuelve participantes de sesiones propiedad del docente autenticado.
CREATE OR REPLACE FUNCTION public.get_teacher_session_progress(p_session_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_result jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('error','Debes iniciar sesión para consultar el progreso.');
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.game_sessions s
    WHERE s.id = p_session_id AND s.teacher_id = auth.uid()
  ) THEN
    RETURN jsonb_build_object('error','No tienes permiso para consultar esta sesión.');
  END IF;
  SELECT jsonb_build_object(
    'session_id', s.id,
    'session_title', s.title,
    'session_status', s.status,
    'participants', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'participant_id', p.id,
        'alias', p.alias,
        'student_name', p.student_name,
        'status', p.status,
        'joined_at', p.joined_at,
        'last_seen_at', p.last_seen_at,
        'completed_rooms', (SELECT count(*)::integer FROM public.room_progress rp WHERE rp.participant_id=p.id AND rp.status='completed'),
        'total_score', (SELECT COALESCE(sum(rp.score),0)::integer FROM public.room_progress rp WHERE rp.participant_id=p.id),
        'total_attempts', (SELECT COALESCE(sum(rp.attempts),0)::integer FROM public.room_progress rp WHERE rp.participant_id=p.id),
        'rooms', COALESCE((
          SELECT jsonb_agg(jsonb_build_object(
            'room_number',rp.room_number,'status',rp.status,'score',rp.score,
            'attempts',rp.attempts,'hints_used',rp.hints_used,
            'started_at',rp.started_at,'completed_at',rp.completed_at,'updated_at',rp.updated_at
          ) ORDER BY rp.room_number)
          FROM public.room_progress rp WHERE rp.participant_id=p.id
        ),'[]'::jsonb)
      ) ORDER BY p.joined_at,p.alias)
      FROM public.participants p WHERE p.session_id=s.id
    ),'[]'::jsonb)
  ) INTO v_result
  FROM public.game_sessions s
  WHERE s.id=p_session_id AND s.teacher_id=auth.uid();
  RETURN COALESCE(v_result,jsonb_build_object('error','No se ha encontrado la sesión.'));
END;
$$;
REVOKE ALL ON FUNCTION public.get_teacher_session_progress(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_teacher_session_progress(uuid) TO authenticated;
