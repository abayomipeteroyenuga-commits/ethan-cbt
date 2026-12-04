CREATE OR REPLACE FUNCTION public.get_my_memberships()
 RETURNS TABLE(institution_id uuid, institution_name text, role text, status text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'private', 'auth', 'pg_temp'
AS $function$
DECLARE
  v_uid uuid;
  v_email text;
BEGIN
  v_uid := private.ensure_profile();
  SELECT lower(email) INTO v_email
  FROM public.profiles
  WHERE user_id = v_uid;

  -- Bootstrap the first institution owner using the verified Neon Auth profile.
  IF NOT EXISTS (SELECT 1 FROM public.institution_members)
     AND v_email = 'abayomipeteroyenuga@gmail.com' THEN
    INSERT INTO public.institution_members(institution_id, user_id, role, status)
    SELECT i.id, v_uid, 'owner', 'active'
    FROM public.institutions i
    WHERE i.slug = 'ethan-digital-academy'
    ON CONFLICT (institution_id, user_id) DO NOTHING;
  END IF;

  RETURN QUERY
  SELECT i.id, i.name, m.role, m.status
  FROM public.institution_members m
  JOIN public.institutions i ON i.id = m.institution_id
  WHERE m.user_id = v_uid
  ORDER BY m.created_at;
END
$function$;
