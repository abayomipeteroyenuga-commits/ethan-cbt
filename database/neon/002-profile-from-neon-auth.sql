CREATE OR REPLACE FUNCTION private.ensure_profile()
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'neon_auth', 'auth', 'pg_temp'
AS $function$ DECLARE v_id uuid:=auth.uid(); v_email text; v_name text; BEGIN IF v_id IS NULL THEN RAISE EXCEPTION 'A valid signed-in account is required'; END IF; SELECT lower(u.email),COALESCE(NULLIF(u.name,''),split_part(u.email,'@',1)) INTO v_email,v_name FROM neon_auth."user" u WHERE u.id=v_id; IF v_email IS NULL THEN RAISE EXCEPTION 'The signed-in Neon Auth account could not be found'; END IF; INSERT INTO public.profiles(user_id,full_name,email,status) VALUES(v_id,v_name,v_email,'active') ON CONFLICT(user_id) DO UPDATE SET email=excluded.email,full_name=COALESCE(NULLIF(public.profiles.full_name,''),excluded.full_name),updated_at=now(); RETURN v_id; END $function$
;
