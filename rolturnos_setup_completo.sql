-- ═══════════════════════════════════════════════════════════════════
-- SETUP COMPLETO — Rolturnos-CORPAC (sxmlsztjdcsrpoivryyh)
-- Ejecutar TODO en SQL Editor del proyecto rolturnos-corpac
-- ═══════════════════════════════════════════════════════════════════

-- =====================================================
-- 1. TABLA estado_app
-- =====================================================
CREATE TABLE IF NOT EXISTS public.estado_app (
  id INTEGER PRIMARY KEY DEFAULT 1,
  data JSONB NOT NULL DEFAULT '{}',
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

INSERT INTO public.estado_app (id, data) VALUES (1, '{}') ON CONFLICT (id) DO NOTHING;

ALTER TABLE public.estado_app ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated read estado_app" ON public.estado_app
  FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Authenticated write estado_app" ON public.estado_app
  FOR ALL USING (auth.role() = 'authenticated');

-- =====================================================
-- 2. TABLA profiles
-- =====================================================
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  username TEXT UNIQUE NOT NULL,
  nombre TEXT NOT NULL,
  abrev TEXT NOT NULL,
  rol TEXT NOT NULL DEFAULT 'user',
  tabs TEXT[] DEFAULT NULL,
  grupo_id TEXT DEFAULT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users read own profile" ON public.profiles
  FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Users update own profile" ON public.profiles
  FOR UPDATE USING (auth.uid() = id);
CREATE POLICY "Admin read all profiles" ON public.profiles
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.rol = 'admin')
  );
CREATE POLICY "Admin insert profiles" ON public.profiles
  FOR INSERT WITH CHECK (
    auth.uid() = id OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.rol = 'admin')
  );
CREATE POLICY "Admin update all profiles" ON public.profiles
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.rol = 'admin')
  );
CREATE POLICY "Admin delete profiles" ON public.profiles
  FOR DELETE USING (
    EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.rol = 'admin')
  );

-- =====================================================
-- 3. TABLA chat_messages
-- =====================================================
CREATE TABLE IF NOT EXISTS public.chat_messages (
  id BIGSERIAL PRIMARY KEY,
  author TEXT NOT NULL,
  author_ini TEXT NOT NULL,
  text TEXT NOT NULL,
  system BOOLEAN DEFAULT FALSE,
  recipient TEXT DEFAULT NULL,
  edited BOOLEAN DEFAULT FALSE,
  deleted BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated read chat" ON public.chat_messages
  FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Authenticated insert chat" ON public.chat_messages
  FOR INSERT WITH CHECK (auth.role() = 'authenticated');
CREATE POLICY "Users update own chat" ON public.chat_messages
  FOR UPDATE USING (author_ini = (SELECT abrev FROM public.profiles WHERE id = auth.uid()));
CREATE POLICY "Users delete own chat" ON public.chat_messages
  FOR DELETE USING (author_ini = (SELECT abrev FROM public.profiles WHERE id = auth.uid()));

-- =====================================================
-- 4. TABLA chat_reactions
-- =====================================================
CREATE TABLE IF NOT EXISTS public.chat_reactions (
  id BIGSERIAL PRIMARY KEY,
  msg_id TEXT NOT NULL,
  emoji TEXT NOT NULL,
  users TEXT[] NOT NULL DEFAULT '{}',
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.chat_reactions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone read reactions" ON public.chat_reactions FOR SELECT USING (true);
CREATE POLICY "Auth insert reactions" ON public.chat_reactions FOR INSERT WITH CHECK (auth.role() = 'authenticated');
CREATE POLICY "Anyone update reactions" ON public.chat_reactions FOR UPDATE USING (true);
CREATE POLICY "Anyone delete reactions" ON public.chat_reactions FOR DELETE USING (true);

-- =====================================================
-- 5. TRIGGER: Auto-crear profile al signUp
-- =====================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, username, nombre, abrev, rol)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'username', split_part(NEW.email, '@', 1)),
    COALESCE(NEW.raw_user_meta_data->>'nombre', NEW.raw_user_meta_data->>'username', split_part(NEW.email, '@', 1)),
    COALESCE(NEW.raw_user_meta_data->>'abrev', NEW.raw_user_meta_data->>'username', split_part(NEW.email, '@', 1)),
    COALESCE(NEW.raw_user_meta_data->>'rol', 'user')
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- =====================================================
-- 6. CREAR 9 USUARIOS con contraseñas temporales
-- =====================================================
-- Passwords: mkoo2024, jeoa2024, admin2024, jefatura2024, etc.
-- Todos auto-confirmados con email_confirmed_at = NOW()

-- 6a. Mkoo (ADMIN)
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, created_at, updated_at,
  confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated', 'authenticated',
  'mkoo@corpac.internal',
  crypt('mkoo2024', gen_salt('bf')),
  NOW(), NOW(), NOW(),
  '', '', '',
  '{"provider":"email","providers":["email"]}',
  '{"username":"Mkoo","nombre":"Marcos Roberto Koo Paz","abrev":"M. KOO","rol":"admin"}'
);

-- 6b. JEOA
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, created_at, updated_at,
  confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated', 'authenticated',
  'jeoa@corpac.internal',
  crypt('jeoa2024', gen_salt('bf')),
  NOW(), NOW(), NOW(),
  '', '', '',
  '{"provider":"email","providers":["email"]}',
  '{"username":"JEOA","nombre":"Jefe de Equipo de Operaciones","abrev":"JEOA","rol":"jeoa"}'
);

-- 6c. ADMINISTRADOR
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, created_at, updated_at,
  confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated', 'authenticated',
  'administrador@corpac.internal',
  crypt('admin2024', gen_salt('bf')),
  NOW(), NOW(), NOW(),
  '', '', '',
  '{"provider":"email","providers":["email"]}',
  '{"username":"ADMINISTRADOR","nombre":"Administrador","abrev":"ADMIN","rol":"jeoa","tabs":["miturno","dashboard","rol","cambios","solicitudes","log","reporte"]}'
);

-- 6d. JEFATURA
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, created_at, updated_at,
  confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated', 'authenticated',
  'jefatura@corpac.internal',
  crypt('jefatura2024', gen_salt('bf')),
  NOW(), NOW(), NOW(),
  '', '', '',
  '{"provider":"email","providers":["email"]}',
  '{"username":"JEFATURA","nombre":"Jefe de Equipo de Operaciones","abrev":"JEFATURA","rol":"jeoa","tabs":["miturno","dashboard","rol","cambios","solicitudes","log","reporte"]}'
);

-- 6e. M. KOO (trabajador)
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, created_at, updated_at,
  confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated', 'authenticated',
  'mkoo.worker@corpac.internal',
  crypt('mkoo2024', gen_salt('bf')),
  NOW(), NOW(), NOW(),
  '', '', '',
  '{"provider":"email","providers":["email"]}',
  '{"username":"M. KOO","nombre":"Marcos Roberto Koo Paz","abrev":"M. KOO","rol":"user"}'
);

-- 6f. J. VILCHEZ
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, created_at, updated_at,
  confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated', 'authenticated',
  'jvilchez@corpac.internal',
  crypt('jvilchez2024', gen_salt('bf')),
  NOW(), NOW(), NOW(),
  '', '', '',
  '{"provider":"email","providers":["email"]}',
  '{"username":"J. VILCHEZ","nombre":"Jacqueline C. Vilchez Aguirre","abrev":"J. VILCHEZ","rol":"user"}'
);

-- 6g. R. CACHO
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, created_at, updated_at,
  confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated', 'authenticated',
  'rcacho@corpac.internal',
  crypt('rcacho2024', gen_salt('bf')),
  NOW(), NOW(), NOW(),
  '', '', '',
  '{"provider":"email","providers":["email"]}',
  '{"username":"R. CACHO","nombre":"Ruswel M. Cacho Paredes","abrev":"R. CACHO","rol":"user"}'
);

-- 6h. F. ASIAN
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, created_at, updated_at,
  confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated', 'authenticated',
  'fasian@corpac.internal',
  crypt('fasian2024', gen_salt('bf')),
  NOW(), NOW(), NOW(),
  '', '', '',
  '{"provider":"email","providers":["email"]}',
  '{"username":"F. ASIAN","nombre":"Frank Dave Asian Castro","abrev":"F. ASIAN","rol":"user"}'
);

-- 6i. F. CHUMPITAZ
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, created_at, updated_at,
  confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated', 'authenticated',
  'fchumpitaz@corpac.internal',
  crypt('fchumpitaz2024', gen_salt('bf')),
  NOW(), NOW(), NOW(),
  '', '', '',
  '{"provider":"email","providers":["email"]}',
  '{"username":"F. CHUMPITAZ","nombre":"Francessca Chumpitaz Court","abrev":"F. CHUMPITAZ","rol":"user"}'
);

-- =====================================================
-- 7. CREAR PROFILES para los 9 usuarios
-- =====================================================
INSERT INTO public.profiles (id, username, nombre, abrev, rol, tabs, grupo_id)
SELECT 
  u.id,
  u.raw_user_meta_data->>'username',
  u.raw_user_meta_data->>'nombre',
  u.raw_user_meta_data->>'abrev',
  u.raw_user_meta_data->>'rol',
  CASE WHEN u.raw_user_meta_data->>'tabs' IS NOT NULL 
    THEN string_to_array(u.raw_user_meta_data->>'tabs', ',')
    ELSE NULL
  END,
  NULL
FROM auth.users u 
WHERE u.email LIKE '%@corpac.internal'
ON CONFLICT (id) DO NOTHING;

-- =====================================================
-- 8. HABILITAR REALTIME
-- =====================================================
ALTER PUBLICATION supabase_realtime ADD TABLE public.estado_app;
ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_reactions;
ALTER PUBLICATION supabase_realtime ADD TABLE public.profiles;

-- =====================================================
-- 9. VERIFICACIÓN
-- =====================================================
SELECT 'TABLAS' as check, table_name 
FROM information_schema.tables 
WHERE table_schema='public' AND table_name IN ('estado_app','profiles','chat_messages','chat_reactions');

SELECT 'USUARIOS' as check, u.email, p.username, p.nombre, p.rol
FROM auth.users u JOIN public.profiles p ON p.id=u.id
WHERE u.email LIKE '%@corpac.internal'
ORDER BY p.rol, p.username;
