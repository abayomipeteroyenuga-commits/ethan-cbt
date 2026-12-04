-- ETHAN CBT Neon foundation. Requires Neon Auth to be provisioned first.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS private;

CREATE TABLE IF NOT EXISTS public.institutions (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   name text NOT NULL,
   slug text NOT NULL,
   status text NOT NULL DEFAULT 'active'::text,
   settings jsonb NOT NULL DEFAULT '{}'::jsonb,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
   updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT institutions_pkey PRIMARY KEY (id),
  CONSTRAINT institutions_slug_key UNIQUE (slug),
  CONSTRAINT institutions_status_check CHECK ((status = ANY (ARRAY['active'::text, 'suspended'::text, 'archived'::text])))
);

CREATE TABLE IF NOT EXISTS public.profiles (
   user_id uuid NOT NULL,
   full_name text,
   email text NOT NULL,
   phone text,
   avatar_url text,
   status text NOT NULL DEFAULT 'active'::text,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
   updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT profiles_email_key UNIQUE (email),
  CONSTRAINT profiles_pkey PRIMARY KEY (user_id),
  CONSTRAINT profiles_status_check CHECK ((status = ANY (ARRAY['active'::text, 'suspended'::text, 'pending'::text]))),
  CONSTRAINT profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES neon_auth."user"(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS public.institution_members (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   institution_id uuid NOT NULL,
   user_id uuid NOT NULL,
   role text NOT NULL,
   status text NOT NULL DEFAULT 'active'::text,
   joined_at timestamp with time zone NOT NULL DEFAULT now(),
   created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT institution_members_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES institutions(id) ON DELETE CASCADE,
  CONSTRAINT institution_members_institution_id_user_id_key UNIQUE (institution_id, user_id),
  CONSTRAINT institution_members_pkey PRIMARY KEY (id),
  CONSTRAINT institution_members_role_check CHECK ((role = ANY (ARRAY['owner'::text, 'admin'::text, 'examiner'::text, 'invigilator'::text, 'candidate'::text]))),
  CONSTRAINT institution_members_status_check CHECK ((status = ANY (ARRAY['active'::text, 'suspended'::text, 'invited'::text, 'removed'::text]))),
  CONSTRAINT institution_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(user_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS public.subjects (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   institution_id uuid NOT NULL,
   name text NOT NULL,
   code text,
   description text,
   created_by uuid,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
   updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT subjects_created_by_fkey FOREIGN KEY (created_by) REFERENCES profiles(user_id) ON DELETE SET NULL,
  CONSTRAINT subjects_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES institutions(id) ON DELETE CASCADE,
  CONSTRAINT subjects_institution_id_name_key UNIQUE (institution_id, name),
  CONSTRAINT subjects_pkey PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS public.question_banks (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   institution_id uuid NOT NULL,
   subject_id uuid,
   name text NOT NULL,
   description text,
   created_by uuid,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
   updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT question_banks_created_by_fkey FOREIGN KEY (created_by) REFERENCES profiles(user_id) ON DELETE SET NULL,
  CONSTRAINT question_banks_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES institutions(id) ON DELETE CASCADE,
  CONSTRAINT question_banks_pkey PRIMARY KEY (id),
  CONSTRAINT question_banks_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS public.questions (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   institution_id uuid NOT NULL,
   bank_id uuid,
   subject_id uuid,
   prompt text NOT NULL,
   question_type text NOT NULL DEFAULT 'multiple_choice'::text,
   explanation text,
   difficulty text,
   media_url text,
   marks numeric(8,2) NOT NULL DEFAULT 1,
   is_active boolean NOT NULL DEFAULT true,
   created_by uuid,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
   updated_at timestamp with time zone NOT NULL DEFAULT now(),
   topic text,
   status text NOT NULL DEFAULT 'published'::text,
  CONSTRAINT questions_bank_id_fkey FOREIGN KEY (bank_id) REFERENCES question_banks(id) ON DELETE SET NULL,
  CONSTRAINT questions_created_by_fkey FOREIGN KEY (created_by) REFERENCES profiles(user_id) ON DELETE SET NULL,
  CONSTRAINT questions_difficulty_check CHECK ((difficulty = ANY (ARRAY['easy'::text, 'medium'::text, 'hard'::text]))),
  CONSTRAINT questions_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES institutions(id) ON DELETE CASCADE,
  CONSTRAINT questions_marks_check CHECK ((marks >= (0)::numeric)),
  CONSTRAINT questions_pkey PRIMARY KEY (id),
  CONSTRAINT questions_question_type_check CHECK ((question_type = ANY (ARRAY['single_choice'::text, 'multiple_choice'::text, 'multiple_select'::text, 'true_false'::text, 'short_answer'::text, 'fill_blank'::text, 'essay'::text]))),
  CONSTRAINT questions_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'published'::text, 'archived'::text]))),
  CONSTRAINT questions_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS public.question_options (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   question_id uuid NOT NULL,
   option_key text NOT NULL,
   option_text text NOT NULL,
   option_order integer NOT NULL DEFAULT 1,
   media_url text,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT question_options_pkey PRIMARY KEY (id),
  CONSTRAINT question_options_question_id_fkey FOREIGN KEY (question_id) REFERENCES questions(id) ON DELETE CASCADE,
  CONSTRAINT question_options_question_id_option_key_key UNIQUE (question_id, option_key),
  CONSTRAINT question_options_question_id_option_order_key UNIQUE (question_id, option_order)
);

CREATE TABLE IF NOT EXISTS public.question_answer_keys (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   question_id uuid NOT NULL,
   correct_option_keys text[] NOT NULL DEFAULT '{}'::text[],
   accepted_answers text[] NOT NULL DEFAULT '{}'::text[],
   marking_scheme jsonb NOT NULL DEFAULT '{}'::jsonb,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
   updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT question_answer_keys_pkey PRIMARY KEY (id),
  CONSTRAINT question_answer_keys_question_id_fkey FOREIGN KEY (question_id) REFERENCES questions(id) ON DELETE CASCADE,
  CONSTRAINT question_answer_keys_question_id_key UNIQUE (question_id)
);

CREATE TABLE IF NOT EXISTS public.exams (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   institution_id uuid NOT NULL,
   subject_id uuid,
   title text NOT NULL,
   exam_code text,
   description text,
   duration_minutes integer NOT NULL DEFAULT 60,
   pass_mark numeric(6,2) NOT NULL DEFAULT 50,
   total_marks numeric(10,2) NOT NULL DEFAULT 0,
   status text NOT NULL DEFAULT 'draft'::text,
   opens_at timestamp with time zone,
   closes_at timestamp with time zone,
   max_attempts integer NOT NULL DEFAULT 1,
   shuffle_questions boolean NOT NULL DEFAULT false,
   shuffle_options boolean NOT NULL DEFAULT false,
   show_results boolean NOT NULL DEFAULT false,
   created_by uuid,
   published_at timestamp with time zone,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
   updated_at timestamp with time zone NOT NULL DEFAULT now(),
   instructions text,
   allow_backtrack boolean NOT NULL DEFAULT true,
   results_released_at timestamp with time zone,
  CONSTRAINT exams_created_by_fkey FOREIGN KEY (created_by) REFERENCES profiles(user_id) ON DELETE SET NULL,
  CONSTRAINT exams_duration_minutes_check CHECK ((duration_minutes > 0)),
  CONSTRAINT exams_institution_id_exam_code_key UNIQUE (institution_id, exam_code),
  CONSTRAINT exams_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES institutions(id) ON DELETE CASCADE,
  CONSTRAINT exams_max_attempts_check CHECK ((max_attempts > 0)),
  CONSTRAINT exams_pass_mark_check CHECK (((pass_mark >= (0)::numeric) AND (pass_mark <= (100)::numeric))),
  CONSTRAINT exams_pkey PRIMARY KEY (id),
  CONSTRAINT exams_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'published'::text, 'closed'::text, 'archived'::text]))),
  CONSTRAINT exams_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS public.exam_questions (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   exam_id uuid NOT NULL,
   question_id uuid NOT NULL,
   question_order integer NOT NULL,
   points numeric(8,2) NOT NULL DEFAULT 1,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT exam_questions_exam_id_fkey FOREIGN KEY (exam_id) REFERENCES exams(id) ON DELETE CASCADE,
  CONSTRAINT exam_questions_exam_id_question_id_key UNIQUE (exam_id, question_id),
  CONSTRAINT exam_questions_exam_id_question_order_key UNIQUE (exam_id, question_order),
  CONSTRAINT exam_questions_pkey PRIMARY KEY (id),
  CONSTRAINT exam_questions_points_check CHECK ((points >= (0)::numeric)),
  CONSTRAINT exam_questions_question_id_fkey FOREIGN KEY (question_id) REFERENCES questions(id) ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS public.candidate_assignments (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   institution_id uuid NOT NULL,
   exam_id uuid NOT NULL,
   candidate_user_id uuid NOT NULL,
   assigned_by uuid,
   status text NOT NULL DEFAULT 'assigned'::text,
   assigned_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT candidate_assignments_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES profiles(user_id) ON DELETE SET NULL,
  CONSTRAINT candidate_assignments_candidate_user_id_fkey FOREIGN KEY (candidate_user_id) REFERENCES profiles(user_id) ON DELETE CASCADE,
  CONSTRAINT candidate_assignments_exam_id_candidate_user_id_key UNIQUE (exam_id, candidate_user_id),
  CONSTRAINT candidate_assignments_exam_id_fkey FOREIGN KEY (exam_id) REFERENCES exams(id) ON DELETE CASCADE,
  CONSTRAINT candidate_assignments_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES institutions(id) ON DELETE CASCADE,
  CONSTRAINT candidate_assignments_pkey PRIMARY KEY (id),
  CONSTRAINT candidate_assignments_status_check CHECK ((status = ANY (ARRAY['assigned'::text, 'started'::text, 'completed'::text, 'revoked'::text])))
);

CREATE TABLE IF NOT EXISTS public.exam_sessions (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   institution_id uuid NOT NULL,
   exam_id uuid NOT NULL,
   candidate_user_id uuid NOT NULL,
   assignment_id uuid,
   attempt_number integer NOT NULL DEFAULT 1,
   status text NOT NULL DEFAULT 'in_progress'::text,
   started_at timestamp with time zone NOT NULL DEFAULT now(),
   deadline_at timestamp with time zone NOT NULL,
   submitted_at timestamp with time zone,
   objective_score numeric(10,2),
   manual_score numeric(10,2),
   total_score numeric(10,2),
   percentage numeric(6,2),
   is_passed boolean,
   released_at timestamp with time zone,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
   updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT exam_sessions_assignment_id_fkey FOREIGN KEY (assignment_id) REFERENCES candidate_assignments(id) ON DELETE SET NULL,
  CONSTRAINT exam_sessions_candidate_user_id_fkey FOREIGN KEY (candidate_user_id) REFERENCES profiles(user_id) ON DELETE CASCADE,
  CONSTRAINT exam_sessions_exam_id_candidate_user_id_attempt_number_key UNIQUE (exam_id, candidate_user_id, attempt_number),
  CONSTRAINT exam_sessions_exam_id_fkey FOREIGN KEY (exam_id) REFERENCES exams(id) ON DELETE RESTRICT,
  CONSTRAINT exam_sessions_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES institutions(id) ON DELETE CASCADE,
  CONSTRAINT exam_sessions_pkey PRIMARY KEY (id),
  CONSTRAINT exam_sessions_status_check CHECK ((status = ANY (ARRAY['in_progress'::text, 'submitted'::text, 'grading'::text, 'graded'::text, 'expired'::text, 'voided'::text])))
);

CREATE TABLE IF NOT EXISTS public.exam_session_questions (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   session_id uuid NOT NULL,
   question_id uuid NOT NULL,
   "position" integer NOT NULL,
   prompt_snapshot text NOT NULL,
   question_type text NOT NULL,
   options_snapshot jsonb NOT NULL DEFAULT '[]'::jsonb,
   points_snapshot numeric(8,2) NOT NULL DEFAULT 1,
   manual_required boolean NOT NULL DEFAULT false,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT exam_session_questions_pkey PRIMARY KEY (id),
  CONSTRAINT exam_session_questions_question_id_fkey FOREIGN KEY (question_id) REFERENCES questions(id) ON DELETE RESTRICT,
  CONSTRAINT exam_session_questions_session_id_fkey FOREIGN KEY (session_id) REFERENCES exam_sessions(id) ON DELETE CASCADE,
  CONSTRAINT exam_session_questions_session_id_position_key UNIQUE (session_id, "position"),
  CONSTRAINT exam_session_questions_session_id_question_id_key UNIQUE (session_id, question_id)
);

CREATE TABLE IF NOT EXISTS public.candidate_answers (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   session_id uuid NOT NULL,
   question_id uuid NOT NULL,
   answer_value jsonb,
   is_correct boolean,
   awarded_score numeric(8,2),
   feedback text,
   marked_by uuid,
   marked_at timestamp with time zone,
   saved_at timestamp with time zone NOT NULL DEFAULT now(),
   created_at timestamp with time zone NOT NULL DEFAULT now(),
   updated_at timestamp with time zone NOT NULL DEFAULT now(),
   selected_option_ids uuid[] NOT NULL DEFAULT '{}'::uuid[],
   answer_text text,
   manual_score numeric(8,2),
   marker_feedback text,
  CONSTRAINT candidate_answers_marked_by_fkey FOREIGN KEY (marked_by) REFERENCES profiles(user_id) ON DELETE SET NULL,
  CONSTRAINT candidate_answers_pkey PRIMARY KEY (id),
  CONSTRAINT candidate_answers_question_id_fkey FOREIGN KEY (question_id) REFERENCES questions(id) ON DELETE RESTRICT,
  CONSTRAINT candidate_answers_session_id_fkey FOREIGN KEY (session_id) REFERENCES exam_sessions(id) ON DELETE CASCADE,
  CONSTRAINT candidate_answers_session_id_question_id_key UNIQUE (session_id, question_id)
);

CREATE TABLE IF NOT EXISTS public.exam_results (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   institution_id uuid NOT NULL,
   exam_id uuid NOT NULL,
   session_id uuid NOT NULL,
   candidate_user_id uuid NOT NULL,
   objective_score numeric(10,2) NOT NULL DEFAULT 0,
   manual_score numeric(10,2) NOT NULL DEFAULT 0,
   total_score numeric(10,2) NOT NULL DEFAULT 0,
   total_marks numeric(10,2) NOT NULL DEFAULT 0,
   percentage numeric(6,2) NOT NULL DEFAULT 0,
   is_passed boolean NOT NULL DEFAULT false,
   released_at timestamp with time zone,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
   updated_at timestamp with time zone NOT NULL DEFAULT now(),
   max_score numeric(10,2) NOT NULL DEFAULT 0,
   decision text NOT NULL DEFAULT 'pending'::text,
   is_published boolean NOT NULL DEFAULT false,
   graded_at timestamp with time zone,
  CONSTRAINT exam_results_candidate_user_id_fkey FOREIGN KEY (candidate_user_id) REFERENCES profiles(user_id) ON DELETE CASCADE,
  CONSTRAINT exam_results_exam_id_fkey FOREIGN KEY (exam_id) REFERENCES exams(id) ON DELETE CASCADE,
  CONSTRAINT exam_results_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES institutions(id) ON DELETE CASCADE,
  CONSTRAINT exam_results_pkey PRIMARY KEY (id),
  CONSTRAINT exam_results_session_id_fkey FOREIGN KEY (session_id) REFERENCES exam_sessions(id) ON DELETE CASCADE,
  CONSTRAINT exam_results_session_id_key UNIQUE (session_id)
);

CREATE TABLE IF NOT EXISTS public.exam_events (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   institution_id uuid NOT NULL,
   session_id uuid NOT NULL,
   candidate_user_id uuid NOT NULL,
   event_type text NOT NULL,
   details jsonb NOT NULL DEFAULT '{}'::jsonb,
   occurred_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT exam_events_candidate_user_id_fkey FOREIGN KEY (candidate_user_id) REFERENCES profiles(user_id) ON DELETE CASCADE,
  CONSTRAINT exam_events_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES institutions(id) ON DELETE CASCADE,
  CONSTRAINT exam_events_pkey PRIMARY KEY (id),
  CONSTRAINT exam_events_session_id_fkey FOREIGN KEY (session_id) REFERENCES exam_sessions(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS public.audit_logs (
   id uuid NOT NULL DEFAULT gen_random_uuid(),
   institution_id uuid,
   actor_user_id uuid,
   action text NOT NULL,
   entity_type text,
   entity_id uuid,
   details jsonb NOT NULL DEFAULT '{}'::jsonb,
   created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT audit_logs_actor_user_id_fkey FOREIGN KEY (actor_user_id) REFERENCES profiles(user_id) ON DELETE SET NULL,
  CONSTRAINT audit_logs_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES institutions(id) ON DELETE SET NULL,
  CONSTRAINT audit_logs_pkey PRIMARY KEY (id)
);

CREATE INDEX IF NOT EXISTS idx_answers_session ON public.candidate_answers USING btree (CREATE INDEX idx_answers_session ON candidate_answers USING btree (session_id));

CREATE INDEX IF NOT EXISTS idx_assignments_candidate ON public.candidate_assignments USING btree (CREATE INDEX idx_assignments_candidate ON candidate_assignments USING btree (candidate_user_id, status));

CREATE INDEX IF NOT EXISTS idx_events_session_time ON public.exam_events USING btree (CREATE INDEX idx_events_session_time ON exam_events USING btree (session_id, occurred_at DESC));

CREATE INDEX IF NOT EXISTS idx_results_institution ON public.exam_results USING btree (CREATE INDEX idx_results_institution ON exam_results USING btree (institution_id, created_at DESC));

CREATE INDEX IF NOT EXISTS idx_sessions_candidate ON public.exam_sessions USING btree (CREATE INDEX idx_sessions_candidate ON exam_sessions USING btree (candidate_user_id, status, started_at DESC));

CREATE INDEX IF NOT EXISTS idx_sessions_exam ON public.exam_sessions USING btree (CREATE INDEX idx_sessions_exam ON exam_sessions USING btree (exam_id, status));

CREATE INDEX IF NOT EXISTS idx_exams_institution ON public.exams USING btree (CREATE INDEX idx_exams_institution ON exams USING btree (institution_id, created_at DESC));

CREATE INDEX IF NOT EXISTS idx_members_user ON public.institution_members USING btree (CREATE INDEX idx_members_user ON institution_members USING btree (user_id, status));

CREATE INDEX IF NOT EXISTS idx_questions_institution ON public.questions USING btree (CREATE INDEX idx_questions_institution ON questions USING btree (institution_id, created_at DESC));

CREATE INDEX IF NOT EXISTS idx_subjects_institution ON public.subjects USING btree (CREATE INDEX idx_subjects_institution ON subjects USING btree (institution_id, name));

CREATE OR REPLACE FUNCTION private.enforce_institution_references()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$ DECLARE v_inst uuid; BEGIN IF TG_TABLE_NAME='question_banks' THEN IF NEW.subject_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.subjects WHERE id=NEW.subject_id AND institution_id=NEW.institution_id) THEN RAISE EXCEPTION 'Question bank subject must belong to the same institution'; END IF; ELSIF TG_TABLE_NAME='questions' THEN IF NEW.subject_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.subjects WHERE id=NEW.subject_id AND institution_id=NEW.institution_id) THEN RAISE EXCEPTION 'Question subject must belong to the same institution'; END IF; IF NEW.bank_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.question_banks WHERE id=NEW.bank_id AND institution_id=NEW.institution_id) THEN RAISE EXCEPTION 'Question bank must belong to the same institution'; END IF; ELSIF TG_TABLE_NAME='exams' THEN IF NEW.subject_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.subjects WHERE id=NEW.subject_id AND institution_id=NEW.institution_id) THEN RAISE EXCEPTION 'Exam subject must belong to the same institution'; END IF; ELSIF TG_TABLE_NAME='exam_questions' THEN SELECT institution_id INTO v_inst FROM public.exams WHERE id=NEW.exam_id; IF v_inst IS NULL OR NOT EXISTS(SELECT 1 FROM public.questions q WHERE q.id=NEW.question_id AND q.institution_id=v_inst AND q.status='published' AND q.is_active) THEN RAISE EXCEPTION 'Exam questions must be published and belong to the exam institution'; END IF; ELSIF TG_TABLE_NAME='candidate_assignments' THEN SELECT institution_id INTO v_inst FROM public.exams WHERE id=NEW.exam_id; IF v_inst IS NULL OR v_inst<>NEW.institution_id THEN RAISE EXCEPTION 'Assignment institution must match the exam institution'; END IF; IF NOT EXISTS(SELECT 1 FROM public.institution_members m WHERE m.institution_id=NEW.institution_id AND m.user_id=NEW.candidate_user_id AND m.role='candidate' AND m.status='active') THEN RAISE EXCEPTION 'Candidate must have an active candidate membership in this institution'; END IF; END IF; RETURN NEW; END $function$


CREATE OR REPLACE FUNCTION private.ensure_profile()
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$ DECLARE v_id uuid:=auth.uid(); v_email text:=lower(auth.jwt()->>'email'); v_name text:=COALESCE(NULLIF(auth.jwt()->>'name',''),NULLIF(auth.jwt()->>'full_name',''),split_part(COALESCE(v_email,''),'@',1)); BEGIN IF v_id IS NULL OR v_email IS NULL THEN RAISE EXCEPTION 'A valid signed-in account is required'; END IF; INSERT INTO public.profiles(user_id,full_name,email,status) VALUES(v_id,v_name,v_email,'active') ON CONFLICT(user_id) DO UPDATE SET email=excluded.email,full_name=COALESCE(NULLIF(public.profiles.full_name,''),excluded.full_name),updated_at=now(); RETURN v_id; END $function$


CREATE OR REPLACE FUNCTION private.has_membership(p_institution_id uuid, p_roles text[] DEFAULT NULL::text[])
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$ SELECT EXISTS(SELECT 1 FROM public.institution_members m WHERE m.institution_id=p_institution_id AND m.user_id=auth.uid() AND m.status='active' AND (p_roles IS NULL OR m.role=ANY(p_roles))) $function$


CREATE OR REPLACE FUNCTION private.is_same_institution_user(p_user_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$ SELECT EXISTS(SELECT 1 FROM public.institution_members mine JOIN public.institution_members theirs ON theirs.institution_id=mine.institution_id WHERE mine.user_id=auth.uid() AND mine.status='active' AND theirs.user_id=p_user_id AND theirs.status='active') $function$


CREATE OR REPLACE FUNCTION public.begin_exam(p_assignment_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'private', 'auth', 'pg_temp'
AS $function$ DECLARE v_a public.candidate_assignments%ROWTYPE; v_e public.exams%ROWTYPE; v_session uuid; v_attempt int; BEGIN SELECT * INTO v_a FROM public.candidate_assignments WHERE id=p_assignment_id AND candidate_user_id=auth.uid() AND status<>'revoked' FOR UPDATE; IF v_a.id IS NULL THEN RAISE EXCEPTION 'This examination is not assigned to your account'; END IF; SELECT * INTO v_e FROM public.exams WHERE id=v_a.exam_id AND institution_id=v_a.institution_id; IF v_e.status<>'published' THEN RAISE EXCEPTION 'This examination is not currently published'; END IF; IF v_e.opens_at IS NOT NULL AND now()<v_e.opens_at THEN RAISE EXCEPTION 'This examination has not opened yet'; END IF; IF v_e.closes_at IS NOT NULL AND now()>v_e.closes_at THEN RAISE EXCEPTION 'The examination window has closed'; END IF; SELECT id INTO v_session FROM public.exam_sessions WHERE assignment_id=p_assignment_id AND candidate_user_id=auth.uid() AND status='in_progress' ORDER BY attempt_number DESC LIMIT 1; IF v_session IS NOT NULL THEN RETURN v_session; END IF; SELECT count(*)+1 INTO v_attempt FROM public.exam_sessions WHERE assignment_id=p_assignment_id; IF v_attempt>v_e.max_attempts THEN RAISE EXCEPTION 'You have used all permitted attempts'; END IF; INSERT INTO public.exam_sessions(institution_id,exam_id,candidate_user_id,assignment_id,attempt_number,status,deadline_at) VALUES(v_a.institution_id,v_e.id,auth.uid(),p_assignment_id,v_attempt,'in_progress',now()+make_interval(mins=>v_e.duration_minutes)) RETURNING id INTO v_session; INSERT INTO public.exam_session_questions(session_id,question_id,position,prompt_snapshot,question_type,options_snapshot,points_snapshot,manual_required) SELECT v_session,q.id,row_number() OVER(ORDER BY CASE WHEN v_e.shuffle_questions THEN random() ELSE eq.question_order::double precision END)::int,q.prompt,q.question_type,COALESCE((SELECT jsonb_agg(jsonb_build_object('id',o.id,'label',o.option_key,'content',o.option_text) ORDER BY CASE WHEN v_e.shuffle_options THEN random() ELSE o.option_order::double precision END) FROM public.question_options o WHERE o.question_id=q.id),'[]'::jsonb),eq.points,CASE WHEN q.question_type='essay' THEN true WHEN q.question_type IN ('short_answer','fill_blank') AND NOT EXISTS(SELECT 1 FROM public.question_answer_keys k WHERE k.question_id=q.id AND cardinality(k.accepted_answers)>0) THEN true ELSE false END FROM public.exam_questions eq JOIN public.questions q ON q.id=eq.question_id WHERE eq.exam_id=v_e.id AND q.status='published' AND q.is_active ORDER BY CASE WHEN v_e.shuffle_questions THEN random() ELSE eq.question_order::double precision END; IF NOT EXISTS(SELECT 1 FROM public.exam_session_questions WHERE session_id=v_session) THEN RAISE EXCEPTION 'This examination has no available published questions'; END IF; UPDATE public.candidate_assignments SET status='started' WHERE id=p_assignment_id; RETURN v_session; END $function$


CREATE OR REPLACE FUNCTION public.create_question_with_key(p_institution_id uuid, p_subject_id uuid, p_bank_id uuid, p_question_type text, p_prompt text, p_difficulty text, p_topic text, p_status text, p_options jsonb, p_correct_option_labels text[], p_accepted_answers text[], p_marking_notes text, p_media_url text, p_explanation text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'private', 'auth', 'pg_temp'
AS $function$ DECLARE v_id uuid; v_opt jsonb; v_order int:=0; BEGIN IF NOT private.has_membership(p_institution_id,ARRAY['owner','admin','question_setter']) THEN RAISE EXCEPTION 'You do not have permission to create questions'; END IF; IF nullif(trim(p_prompt),'') IS NULL THEN RAISE EXCEPTION 'Question prompt is required'; END IF; IF p_question_type NOT IN ('single_choice','multiple_choice','multiple_select','true_false','short_answer','fill_blank','essay') THEN RAISE EXCEPTION 'Unsupported question type'; END IF; INSERT INTO public.questions(institution_id,subject_id,bank_id,prompt,question_type,difficulty,topic,status,media_url,explanation,created_by,is_active) VALUES(p_institution_id,p_subject_id,p_bank_id,trim(p_prompt),p_question_type,COALESCE(p_difficulty,'medium'),p_topic,COALESCE(p_status,'published'),p_media_url,p_explanation,auth.uid(),COALESCE(p_status,'published')='published') RETURNING id INTO v_id; FOR v_opt IN SELECT value FROM jsonb_array_elements(COALESCE(p_options,'[]'::jsonb)) LOOP v_order:=v_order+1; INSERT INTO public.question_options(question_id,option_key,option_text,option_order) VALUES(v_id,v_opt->>'label',v_opt->>'content',COALESCE((v_opt->>'order')::int,v_order)); END LOOP; INSERT INTO public.question_answer_keys(question_id,correct_option_keys,accepted_answers,marking_scheme) VALUES(v_id,COALESCE(p_correct_option_labels,'{}'),COALESCE(p_accepted_answers,'{}'),jsonb_build_object('notes',p_marking_notes)); INSERT INTO public.audit_logs(institution_id,actor_user_id,action,entity_type,entity_id) VALUES(p_institution_id,auth.uid(),'question.created','question',v_id); RETURN v_id; END $function$


CREATE OR REPLACE FUNCTION public.get_exam_session(p_session_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$
DECLARE v_s public.exam_sessions%ROWTYPE; v_e public.exams%ROWTYPE; v_questions jsonb;
BEGIN
 SELECT * INTO v_s FROM public.exam_sessions WHERE id=p_session_id AND candidate_user_id=auth.uid();
 IF v_s.id IS NULL THEN RAISE EXCEPTION 'Examination session not found'; END IF;
 IF v_s.status<>'in_progress' THEN RAISE EXCEPTION 'This examination session is no longer active'; END IF;
 SELECT * INTO v_e FROM public.exams WHERE id=v_s.exam_id;
 SELECT COALESCE(jsonb_agg(jsonb_build_object(
 'question_id',sq.question_id,'prompt',sq.prompt_snapshot,'question_type',sq.question_type,'points',sq.points_snapshot,
 'media_url',q.media_url,'options',sq.options_snapshot,
 'saved_answer',jsonb_build_object('selected_option_ids',COALESCE(a.selected_option_ids,'{}'::uuid[]),'answer_text',a.answer_text)
 ) ORDER BY sq.position),'[]'::jsonb) INTO v_questions
 FROM public.exam_session_questions sq JOIN public.questions q ON q.id=sq.question_id
 LEFT JOIN public.candidate_answers a ON a.session_id=sq.session_id AND a.question_id=sq.question_id
 WHERE sq.session_id=p_session_id;
 RETURN jsonb_build_object('exam',jsonb_build_object('id',v_e.id,'title',v_e.title,'instructions',v_e.instructions,'allow_backtrack',v_e.allow_backtrack),
 'session',jsonb_build_object('id',v_s.id,'attempt_number',v_s.attempt_number,'remaining_seconds',GREATEST(0,extract(epoch FROM (v_s.deadline_at-now()))::int)),
 'secondsLeft',GREATEST(0,extract(epoch FROM (v_s.deadline_at-now()))::int),'questions',v_questions);
END $function$


CREATE OR REPLACE FUNCTION public.get_institution_members(p_institution_id uuid)
 RETURNS TABLE(user_id uuid, full_name text, email text, role text, status text, joined_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'private', 'auth', 'pg_temp'
AS $function$
BEGIN
 IF NOT private.has_membership(p_institution_id,ARRAY['owner','admin','examiner','invigilator']) THEN RAISE EXCEPTION 'Institution access denied'; END IF;
 RETURN QUERY SELECT p.user_id,p.full_name,p.email,m.role,m.status,m.joined_at FROM public.institution_members m JOIN public.profiles p ON p.user_id=m.user_id WHERE m.institution_id=p_institution_id ORDER BY m.created_at DESC;
END $function$


CREATE OR REPLACE FUNCTION public.get_my_assigned_exams()
 RETURNS TABLE(assignment_id uuid, title text, subject_name text, duration_minutes integer, exam_code text, assignment_status text, attempts_used integer, max_attempts integer, opens_at timestamp with time zone, closes_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$
BEGIN
 RETURN QUERY SELECT a.id,e.title,COALESCE(s.name,'General'),e.duration_minutes,e.exam_code,
 CASE WHEN EXISTS(SELECT 1 FROM public.exam_sessions es WHERE es.assignment_id=a.id AND es.status='in_progress') THEN 'in_progress' ELSE a.status END,
 (SELECT count(*)::int FROM public.exam_sessions es WHERE es.assignment_id=a.id AND es.status IN ('submitted','grading','graded','expired')),
 e.max_attempts,e.opens_at,e.closes_at
 FROM public.candidate_assignments a JOIN public.exams e ON e.id=a.exam_id LEFT JOIN public.subjects s ON s.id=e.subject_id
 WHERE a.candidate_user_id=auth.uid() AND a.status<>'revoked' AND e.status='published'
 ORDER BY e.opens_at NULLS FIRST,e.created_at DESC;
END $function$


CREATE OR REPLACE FUNCTION public.get_my_memberships()
 RETURNS TABLE(institution_id uuid, institution_name text, role text, status text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'private', 'auth', 'pg_temp'
AS $function$
DECLARE v_uid uuid; v_email text;
BEGIN
 v_uid:=private.ensure_profile(); v_email:=lower(auth.jwt()->>'email');
 IF NOT EXISTS(SELECT 1 FROM public.institution_members) AND v_email='fedora4jesus@gmail.com' THEN
   INSERT INTO public.institution_members(institution_id,user_id,role,status)
   SELECT i.id,v_uid,'owner','active' FROM public.institutions i WHERE i.slug='ethan-digital-academy'
   ON CONFLICT(institution_id,user_id) DO NOTHING;
 END IF;
 RETURN QUERY SELECT i.id,i.name,m.role,m.status FROM public.institution_members m JOIN public.institutions i ON i.id=m.institution_id WHERE m.user_id=v_uid ORDER BY m.created_at;
END $function$


CREATE OR REPLACE FUNCTION public.get_my_published_results()
 RETURNS TABLE(exam_title text, total_score numeric, max_score numeric, percentage numeric, decision text, released_at timestamp with time zone)
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$
 SELECT e.title,r.total_score,r.max_score,r.percentage,r.decision,r.released_at
 FROM public.exam_results r JOIN public.exams e ON e.id=r.exam_id
 WHERE r.candidate_user_id=auth.uid() AND r.is_published=true ORDER BY r.released_at DESC
$function$


CREATE OR REPLACE FUNCTION public.manage_institution_member(p_institution_id uuid, p_email text, p_role text, p_full_name text, p_status text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'private', 'auth', 'pg_temp'
AS $function$ DECLARE v_user uuid; v_actor_role text; v_email text:=lower(trim(p_email)); BEGIN SELECT role INTO v_actor_role FROM public.institution_members WHERE institution_id=p_institution_id AND user_id=auth.uid() AND status='active'; IF COALESCE(v_actor_role,'') NOT IN ('owner','admin') THEN RAISE EXCEPTION 'Only an owner or administrator can manage members'; END IF; IF p_role NOT IN ('owner','admin','question_setter','examiner','invigilator','candidate') THEN RAISE EXCEPTION 'Invalid member role'; END IF; IF v_actor_role='admin' AND p_role IN ('owner','admin') THEN RAISE EXCEPTION 'Administrators cannot assign owner or administrator roles'; END IF; IF p_status NOT IN ('active','suspended') THEN RAISE EXCEPTION 'Invalid membership status'; END IF; SELECT user_id INTO v_user FROM public.profiles WHERE email=v_email; IF v_user IS NULL THEN RAISE EXCEPTION 'This user has not registered for ETHAN CBT yet. Ask them to create an account first.'; END IF; IF v_user=auth.uid() AND p_status='suspended' THEN RAISE EXCEPTION 'You cannot suspend your own access'; END IF; UPDATE public.profiles SET full_name=COALESCE(NULLIF(trim(p_full_name),''),full_name),updated_at=now() WHERE user_id=v_user; INSERT INTO public.institution_members(institution_id,user_id,role,status) VALUES(p_institution_id,v_user,p_role,p_status) ON CONFLICT(institution_id,user_id) DO UPDATE SET role=excluded.role,status=excluded.status; INSERT INTO public.audit_logs(institution_id,actor_user_id,action,entity_type,entity_id,details) VALUES(p_institution_id,auth.uid(),'member.updated','institution_member',v_user,jsonb_build_object('role',p_role,'status',p_status)); RETURN jsonb_build_object('user_id',v_user,'email',v_email,'role',p_role,'status',p_status); END $function$


CREATE OR REPLACE FUNCTION public.mark_candidate_answer(p_session_id uuid, p_question_id uuid, p_awarded_score numeric, p_feedback text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'private', 'auth', 'pg_temp'
AS $function$ DECLARE v_inst uuid; v_max numeric; v_pending int; v_obj numeric; v_manual numeric; v_total numeric; v_max_total numeric; v_pass numeric; v_exam uuid; v_show boolean; v_pct numeric; v_passed boolean; BEGIN SELECT s.institution_id,s.exam_id INTO v_inst,v_exam FROM public.exam_sessions s WHERE s.id=p_session_id; IF v_inst IS NULL OR NOT private.has_membership(v_inst,ARRAY['owner','admin','examiner']) THEN RAISE EXCEPTION 'Examiner access required'; END IF; SELECT points_snapshot INTO v_max FROM public.exam_session_questions WHERE session_id=p_session_id AND question_id=p_question_id AND manual_required=true; IF v_max IS NULL OR p_awarded_score<0 OR p_awarded_score>v_max THEN RAISE EXCEPTION 'Mark must be between zero and the available points'; END IF; INSERT INTO public.candidate_answers(session_id,question_id,answer_value,selected_option_ids,answer_text) VALUES(p_session_id,p_question_id,'{}'::jsonb,'{}',NULL) ON CONFLICT(session_id,question_id) DO NOTHING; UPDATE public.candidate_answers SET manual_score=p_awarded_score,awarded_score=p_awarded_score,marker_feedback=p_feedback,feedback=p_feedback,marked_by=auth.uid(),marked_at=now(),updated_at=now() WHERE session_id=p_session_id AND question_id=p_question_id; SELECT count(*) INTO v_pending FROM public.exam_session_questions sq LEFT JOIN public.candidate_answers a ON a.session_id=sq.session_id AND a.question_id=sq.question_id WHERE sq.session_id=p_session_id AND sq.manual_required AND a.manual_score IS NULL; IF v_pending=0 THEN SELECT COALESCE(objective_score,0) INTO v_obj FROM public.exam_sessions WHERE id=p_session_id; SELECT COALESCE(sum(manual_score),0) INTO v_manual FROM public.candidate_answers WHERE session_id=p_session_id; SELECT COALESCE(sum(points_snapshot),0) INTO v_max_total FROM public.exam_session_questions WHERE session_id=p_session_id; SELECT pass_mark,show_results INTO v_pass,v_show FROM public.exams WHERE id=v_exam; v_total:=v_obj+v_manual; v_pct:=CASE WHEN v_max_total>0 THEN round(v_total/v_max_total*100,2) ELSE 0 END; v_passed:=v_pct>=COALESCE(v_pass,50); UPDATE public.exam_sessions SET manual_score=v_manual,total_score=v_total,percentage=v_pct,is_passed=v_passed,status='graded',released_at=CASE WHEN v_show THEN now() ELSE NULL END,updated_at=now() WHERE id=p_session_id; UPDATE public.exam_results SET manual_score=v_manual,total_score=v_total,total_marks=v_max_total,max_score=v_max_total,percentage=v_pct,is_passed=v_passed,decision=CASE WHEN v_passed THEN 'pass' ELSE 'fail' END,graded_at=now(),is_published=COALESCE(v_show,false),released_at=CASE WHEN v_show THEN now() ELSE NULL END,updated_at=now() WHERE session_id=p_session_id; END IF; RETURN jsonb_build_object('manual_questions_pending',v_pending); END $function$


CREATE OR REPLACE FUNCTION public.record_exam_event(p_session_id uuid, p_event_type text, p_details jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$
DECLARE v_s public.exam_sessions%ROWTYPE;
BEGIN
 SELECT * INTO v_s FROM public.exam_sessions WHERE id=p_session_id AND candidate_user_id=auth.uid();
 IF v_s.id IS NULL OR v_s.status<>'in_progress' THEN RAISE EXCEPTION 'Active examination session not found'; END IF;
 INSERT INTO public.exam_events(institution_id,session_id,candidate_user_id,event_type,details) VALUES(v_s.institution_id,p_session_id,auth.uid(),left(p_event_type,80),COALESCE(p_details,'{}'::jsonb));
 RETURN jsonb_build_object('recorded',true);
END $function$


CREATE OR REPLACE FUNCTION public.release_exam_results(p_exam_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'private', 'auth', 'pg_temp'
AS $function$ DECLARE v_inst uuid; v_count int; BEGIN SELECT institution_id INTO v_inst FROM public.exams WHERE id=p_exam_id; IF v_inst IS NULL OR NOT private.has_membership(v_inst,ARRAY['owner','admin']) THEN RAISE EXCEPTION 'Only an institution owner or administrator can release results'; END IF; UPDATE public.exam_results SET is_published=true,released_at=now(),decision=CASE WHEN is_passed THEN 'pass' ELSE 'fail' END,updated_at=now() WHERE exam_id=p_exam_id AND (SELECT status FROM public.exam_sessions s WHERE s.id=exam_results.session_id)='graded'; GET DIAGNOSTICS v_count=ROW_COUNT; UPDATE public.exam_sessions SET released_at=now() WHERE exam_id=p_exam_id AND status='graded'; UPDATE public.exams SET results_released_at=now(),updated_at=now() WHERE id=p_exam_id; RETURN jsonb_build_object('released_count',v_count); END $function$


CREATE OR REPLACE FUNCTION public.save_candidate_answer(p_session_id uuid, p_question_id uuid, p_selected_option_ids uuid[], p_answer_text text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$
DECLARE v_s public.exam_sessions%ROWTYPE; v_allowed int; v_selected int;
BEGIN
 SELECT * INTO v_s FROM public.exam_sessions WHERE id=p_session_id AND candidate_user_id=auth.uid() FOR UPDATE;
 IF v_s.id IS NULL OR v_s.status<>'in_progress' THEN RAISE EXCEPTION 'Active examination session not found'; END IF;
 IF now()>v_s.deadline_at THEN RETURN jsonb_build_object('status','time_expired'); END IF;
 IF NOT EXISTS(SELECT 1 FROM public.exam_session_questions WHERE session_id=p_session_id AND question_id=p_question_id) THEN RAISE EXCEPTION 'Question does not belong to this examination session'; END IF;
 SELECT count(*) INTO v_allowed FROM public.question_options o JOIN public.exam_session_questions sq ON sq.question_id=o.question_id WHERE sq.session_id=p_session_id AND sq.question_id=p_question_id AND o.id=ANY(COALESCE(p_selected_option_ids,'{}'));
 SELECT cardinality(COALESCE(p_selected_option_ids,'{}')) INTO v_selected;
 IF v_allowed<>v_selected THEN RAISE EXCEPTION 'One or more selected options are invalid'; END IF;
 INSERT INTO public.candidate_answers(session_id,question_id,selected_option_ids,answer_text,answer_value,saved_at,updated_at)
 VALUES(p_session_id,p_question_id,COALESCE(p_selected_option_ids,'{}'),p_answer_text,jsonb_build_object('selected_option_ids',COALESCE(p_selected_option_ids,'{}'),'answer_text',p_answer_text),now(),now())
 ON CONFLICT(session_id,question_id) DO UPDATE SET selected_option_ids=excluded.selected_option_ids,answer_text=excluded.answer_text,answer_value=excluded.answer_value,saved_at=now(),updated_at=now();
 RETURN jsonb_build_object('status','saved','saved_at',now());
END $function$


CREATE OR REPLACE FUNCTION public.submit_exam(p_session_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$ DECLARE v_s public.exam_sessions%ROWTYPE; v_q record; v_answer public.candidate_answers%ROWTYPE; v_correct text[]; v_selected text[]; v_accepted text[]; v_obj numeric:=0; v_manual numeric:=0; v_max numeric:=0; v_pending int:=0; v_pass numeric; v_total numeric; v_pct numeric; v_is_pass boolean; v_show boolean:=false; v_published boolean:=false; BEGIN SELECT * INTO v_s FROM public.exam_sessions WHERE id=p_session_id AND candidate_user_id=auth.uid() FOR UPDATE; IF v_s.id IS NULL THEN RAISE EXCEPTION 'Examination session not found'; END IF; IF v_s.status IN ('submitted','grading','graded') THEN SELECT is_published INTO v_published FROM public.exam_results WHERE session_id=p_session_id; IF COALESCE(v_published,false) THEN RETURN (SELECT jsonb_build_object('status','already_submitted','published',true,'total_score',r.total_score,'max_score',r.max_score,'percentage',r.percentage,'decision',r.decision) FROM public.exam_results r WHERE r.session_id=p_session_id); END IF; RETURN jsonb_build_object('status','already_submitted','published',false); END IF; IF v_s.status<>'in_progress' THEN RAISE EXCEPTION 'This session cannot be submitted'; END IF; SELECT pass_mark,show_results INTO v_pass,v_show FROM public.exams WHERE id=v_s.exam_id; FOR v_q IN SELECT sq.question_id,sq.points_snapshot,sq.manual_required,q.question_type,k.correct_option_keys,k.accepted_answers FROM public.exam_session_questions sq JOIN public.questions q ON q.id=sq.question_id LEFT JOIN public.question_answer_keys k ON k.question_id=q.id WHERE sq.session_id=p_session_id LOOP v_max:=v_max+v_q.points_snapshot; SELECT * INTO v_answer FROM public.candidate_answers WHERE session_id=p_session_id AND question_id=v_q.question_id; IF v_q.manual_required THEN INSERT INTO public.candidate_answers(session_id,question_id,answer_value,selected_option_ids,answer_text) VALUES(p_session_id,v_q.question_id,'{}'::jsonb,'{}',NULL) ON CONFLICT(session_id,question_id) DO NOTHING; v_pending:=v_pending+1; CONTINUE; END IF; IF v_q.question_type IN ('single_choice','multiple_choice','multiple_select','true_false') THEN SELECT COALESCE(array_agg(o.option_key ORDER BY o.option_key),'{}') INTO v_selected FROM public.question_options o WHERE o.id=ANY(COALESCE(v_answer.selected_option_ids,'{}')); v_correct:=COALESCE(v_q.correct_option_keys,'{}'); IF cardinality(v_correct)>0 AND v_selected @> v_correct AND v_correct @> v_selected THEN v_obj:=v_obj+v_q.points_snapshot; UPDATE public.candidate_answers SET is_correct=true,awarded_score=v_q.points_snapshot WHERE session_id=p_session_id AND question_id=v_q.question_id; ELSE UPDATE public.candidate_answers SET is_correct=false,awarded_score=0 WHERE session_id=p_session_id AND question_id=v_q.question_id; END IF; ELSE SELECT COALESCE(v_q.accepted_answers,'{}') INTO v_accepted; IF cardinality(v_accepted)>0 AND EXISTS(SELECT 1 FROM unnest(v_accepted) a WHERE lower(trim(a))=lower(trim(COALESCE(v_answer.answer_text,'')))) THEN v_obj:=v_obj+v_q.points_snapshot; UPDATE public.candidate_answers SET is_correct=true,awarded_score=v_q.points_snapshot WHERE session_id=p_session_id AND question_id=v_q.question_id; ELSE UPDATE public.candidate_answers SET is_correct=false,awarded_score=0 WHERE session_id=p_session_id AND question_id=v_q.question_id; END IF; END IF; END LOOP; v_total:=v_obj+v_manual; v_pct:=CASE WHEN v_max>0 THEN round(v_total/v_max*100,2) ELSE 0 END; v_is_pass:=v_pct>=COALESCE(v_pass,50); v_published:=v_pending=0 AND v_show; UPDATE public.exam_sessions SET status=CASE WHEN v_pending>0 THEN 'grading' ELSE 'graded' END,submitted_at=now(),objective_score=v_obj,manual_score=v_manual,total_score=v_total,percentage=v_pct,is_passed=v_is_pass,released_at=CASE WHEN v_published THEN now() ELSE NULL END,updated_at=now() WHERE id=p_session_id; INSERT INTO public.exam_results(institution_id,exam_id,session_id,candidate_user_id,objective_score,manual_score,total_score,total_marks,max_score,percentage,is_passed,decision,is_published,released_at,graded_at) VALUES(v_s.institution_id,v_s.exam_id,p_session_id,v_s.candidate_user_id,v_obj,v_manual,v_total,v_max,v_max,v_pct,v_is_pass,CASE WHEN v_is_pass THEN 'pass' ELSE 'fail' END,v_published,CASE WHEN v_published THEN now() ELSE NULL END,CASE WHEN v_pending=0 THEN now() ELSE NULL END) ON CONFLICT(session_id) DO UPDATE SET objective_score=excluded.objective_score,total_score=excluded.total_score,total_marks=excluded.total_marks,max_score=excluded.max_score,percentage=excluded.percentage,is_passed=excluded.is_passed,decision=excluded.decision,is_published=excluded.is_published,released_at=excluded.released_at,graded_at=excluded.graded_at,updated_at=now(); UPDATE public.candidate_assignments SET status='completed' WHERE id=v_s.assignment_id; IF v_published THEN RETURN jsonb_build_object('status','submitted','published',true,'total_score',v_total,'max_score',v_max,'percentage',v_pct,'decision',CASE WHEN v_is_pass THEN 'pass' ELSE 'fail' END,'manual_questions_pending',0); END IF; RETURN jsonb_build_object('status',CASE WHEN v_pending>0 THEN 'grading' ELSE 'submitted' END,'published',false,'manual_questions_pending',v_pending); END $function$


ALTER TABLE public.institutions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.institution_members ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.subjects ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.question_banks ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.questions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.question_options ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.question_answer_keys ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.exams ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.exam_questions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.candidate_assignments ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.exam_sessions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.exam_session_questions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.candidate_answers ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.exam_results ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.exam_events ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY audit_staff_read ON public.audit_logs FOR SELECT TO authenticated USING (((institution_id IS NOT NULL) AND private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text])));

CREATE POLICY answers_staff_read ON public.candidate_answers FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM exam_sessions s
  WHERE ((s.id = candidate_answers.session_id) AND private.has_membership(s.institution_id, ARRAY['owner'::text, 'admin'::text, 'examiner'::text])))));

CREATE POLICY assignments_read ON public.candidate_assignments FOR SELECT TO authenticated USING (((candidate_user_id = auth.uid()) OR private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'examiner'::text, 'invigilator'::text])));

CREATE POLICY assignments_staff_insert ON public.candidate_assignments FOR INSERT TO authenticated WITH CHECK (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text]));

CREATE POLICY assignments_staff_update ON public.candidate_assignments FOR UPDATE TO authenticated USING (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text])) WITH CHECK (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text]));

CREATE POLICY events_staff_read ON public.exam_events FOR SELECT TO authenticated USING (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'invigilator'::text]));

CREATE POLICY exam_questions_staff_insert ON public.exam_questions FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM exams e
  WHERE ((e.id = exam_questions.exam_id) AND private.has_membership(e.institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text])))));

CREATE POLICY exam_questions_staff_read ON public.exam_questions FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM exams e
  WHERE ((e.id = exam_questions.exam_id) AND private.has_membership(e.institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text, 'examiner'::text])))));

CREATE POLICY results_staff_read ON public.exam_results FOR SELECT TO authenticated USING (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'examiner'::text]));

CREATE POLICY session_questions_staff_read ON public.exam_session_questions FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM exam_sessions s
  WHERE ((s.id = exam_session_questions.session_id) AND private.has_membership(s.institution_id, ARRAY['owner'::text, 'admin'::text, 'examiner'::text, 'invigilator'::text])))));

CREATE POLICY sessions_staff_read ON public.exam_sessions FOR SELECT TO authenticated USING (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'examiner'::text, 'invigilator'::text]));

CREATE POLICY exams_member_read ON public.exams FOR SELECT TO authenticated USING (private.has_membership(institution_id));

CREATE POLICY exams_staff_insert ON public.exams FOR INSERT TO authenticated WITH CHECK (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text]));

CREATE POLICY exams_staff_update ON public.exams FOR UPDATE TO authenticated USING (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text])) WITH CHECK (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text]));

CREATE POLICY membership_read ON public.institution_members FOR SELECT TO authenticated USING (((user_id = auth.uid()) OR private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'examiner'::text, 'invigilator'::text])));

CREATE POLICY institution_member_read ON public.institutions FOR SELECT TO authenticated USING (private.has_membership(id));

CREATE POLICY profile_self_or_colleague ON public.profiles FOR SELECT TO authenticated USING (((user_id = auth.uid()) OR private.is_same_institution_user(user_id)));

CREATE POLICY profile_self_update ON public.profiles FOR UPDATE TO authenticated USING ((user_id = auth.uid())) WITH CHECK ((user_id = auth.uid()));

CREATE POLICY answer_keys_staff_read ON public.question_answer_keys FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM questions q
  WHERE ((q.id = question_answer_keys.question_id) AND private.has_membership(q.institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text])))));

CREATE POLICY banks_staff_insert ON public.question_banks FOR INSERT TO authenticated WITH CHECK (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text]));

CREATE POLICY banks_staff_read ON public.question_banks FOR SELECT TO authenticated USING (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text, 'examiner'::text]));

CREATE POLICY options_staff_insert ON public.question_options FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM questions q
  WHERE ((q.id = question_options.question_id) AND private.has_membership(q.institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text])))));

CREATE POLICY options_staff_read ON public.question_options FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM questions q
  WHERE ((q.id = question_options.question_id) AND private.has_membership(q.institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text, 'examiner'::text])))));

CREATE POLICY questions_staff_insert ON public.questions FOR INSERT TO authenticated WITH CHECK (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text]));

CREATE POLICY questions_staff_read ON public.questions FOR SELECT TO authenticated USING (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text, 'examiner'::text]));

CREATE POLICY questions_staff_update ON public.questions FOR UPDATE TO authenticated USING (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text])) WITH CHECK (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text]));

CREATE POLICY subjects_member_read ON public.subjects FOR SELECT TO authenticated USING (private.has_membership(institution_id));

CREATE POLICY subjects_staff_insert ON public.subjects FOR INSERT TO authenticated WITH CHECK (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text]));

CREATE POLICY subjects_staff_update ON public.subjects FOR UPDATE TO authenticated USING (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text])) WITH CHECK (private.has_membership(institution_id, ARRAY['owner'::text, 'admin'::text, 'question_setter'::text]));

CREATE TRIGGER candidate_assignments_institution_guard BEFORE INSERT OR UPDATE OF institution_id, exam_id, candidate_user_id ON candidate_assignments FOR EACH ROW EXECUTE FUNCTION private.enforce_institution_references();

CREATE TRIGGER exam_questions_institution_guard BEFORE INSERT OR UPDATE OF exam_id, question_id ON exam_questions FOR EACH ROW EXECUTE FUNCTION private.enforce_institution_references();

CREATE TRIGGER exams_institution_guard BEFORE INSERT OR UPDATE OF institution_id, subject_id ON exams FOR EACH ROW EXECUTE FUNCTION private.enforce_institution_references();

CREATE TRIGGER question_banks_institution_guard BEFORE INSERT OR UPDATE OF institution_id, subject_id ON question_banks FOR EACH ROW EXECUTE FUNCTION private.enforce_institution_references();

CREATE TRIGGER questions_institution_guard BEFORE INSERT OR UPDATE OF institution_id, subject_id, bank_id ON questions FOR EACH ROW EXECUTE FUNCTION private.enforce_institution_references();

INSERT INTO public.institutions(name,slug,status) VALUES ('Ethan Digital Academy','ethan-digital-academy','active') ON CONFLICT(slug) DO NOTHING;

GRANT USAGE ON SCHEMA public,private,auth TO authenticated;

GRANT SELECT,INSERT,UPDATE ON public.subjects,public.question_banks,public.questions,public.exams,public.exam_questions,public.candidate_assignments TO authenticated;

GRANT SELECT ON public.institutions,public.profiles,public.institution_members,public.question_options,public.exam_sessions,public.exam_session_questions,public.candidate_answers,public.exam_results,public.exam_events,public.audit_logs,public.question_answer_keys TO authenticated;

REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC;

REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA private FROM PUBLIC;

GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO authenticated;

GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA private TO authenticated;

GRANT EXECUTE ON FUNCTION auth.uid() TO authenticated;

GRANT EXECUTE ON FUNCTION auth.jwt() TO authenticated;
