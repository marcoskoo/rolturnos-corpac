-- ═══════════════════════════════════════════════════
-- MIGRACIÓN AUTH: Crear usuarios en Supabase Auth
-- Rolturnos v93 → Migración de hashes SHA-256 a Supabase Auth
-- ═══════════════════════════════════════════════════
--
-- PASOS PREVIOS (en Supabase Dashboard):
-- 1. Ir a Authentication → Settings → desactivar "Confirm email"
--    (los usuarios internos no necesitan confirmación por email)
-- 2. Ir a Authentication → Settings → desactivar "Enable email auto-confirm"
--    si está activado, o activarlo para que signUp funcione sin confirmación
-- 3. Configurar Rate Limiting: Authentication → Settings → 
--    Max login attempts = 5, Time window = 60 seconds
--
-- EJECUCIÓN:
-- 1. Ir a Supabase Dashboard → SQL Editor
-- 2. Ejecutar este script completo
-- 3. Verificar que los usuarios aparecen en Authentication → Users
--
-- NOTA: Las contraseñas son las originales (no los hashes).
-- Supabase Auth las hashea internamente con bcrypt.
-- ═══════════════════════════════════════════════════

-- =====================================================
-- 1. CREAR TABLA profiles (metadata de usuarios)
-- =====================================================
-- Esta tabla almacena rol, tabs, grupoId y datos adicionales
-- que antes estaban en USUARIOS[] y E.cuentas[]

CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  username TEXT UNIQUE NOT NULL,        -- Ej: 'Mkoo', 'M. KOO', 'JEOA'
  nombre TEXT NOT NULL,                 -- Nombre completo
  abrev TEXT NOT NULL,                  -- Abreviatura
  rol TEXT NOT NULL DEFAULT 'user',     -- 'admin', 'jeoa', 'user'
  tabs TEXT[] DEFAULT NULL,             -- Tabs accesibles (array)
  grupo_id TEXT DEFAULT NULL,           -- Grupo ocupacional
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- RLS: los usuarios solo pueden leer su propio profile
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can read own profile" ON public.profiles
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON public.profiles
  FOR UPDATE USING (auth.uid() = id);

-- Admin y service_role pueden leer todos los profiles
CREATE POLICY "Admin can read all profiles" ON public.profiles
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.profiles p 
      WHERE p.id = auth.uid() AND p.rol = 'admin'
    )
  );

CREATE POLICY "Admin can insert profiles" ON public.profiles
  FOR INSERT WITH CHECK (
    auth.uid() = id OR 
    EXISTS (
      SELECT 1 FROM public.profiles p 
      WHERE p.id = auth.uid() AND p.rol = 'admin'
    )
  );

CREATE POLICY "Admin can update all profiles" ON public.profiles
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM public.profiles p 
      WHERE p.id = auth.uid() AND p.rol = 'admin'
    )
  );

CREATE POLICY "Admin can delete profiles" ON public.profiles
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM public.profiles p 
      WHERE p.id = auth.uid() AND p.rol = 'admin'
    )
  );

-- =====================================================
-- 2. CREAR USUARIOS EN auth.users
-- =====================================================
-- NOTA IMPORTANTE: Las contraseñas aquí son las REALES 
-- (antes estaban hasheadas con SHA-256 en el cliente).
-- Supabase Auth las hashea internamente con bcrypt.
--
-- Email pattern: {username_normalizado}@corpac.internal
-- donde username_normalizado = lowercase, sin espacios ni puntos

-- 2a. Admin total: Mkoo
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  created_at, updated_at, confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated',
  'authenticated',
  'mkoo@corpac.internal',
  '',  -- password se setea abajo con auth.users_update
  NOW(),
  NOW(), NOW(), '', '', '',
  '{"provider": "email", "providers": ["email"]}',
  '{"username": "Mkoo", "nombre": "Marcos Roberto Koo Paz", "abrev": "M. KOO", "rol": "admin"}'
);

-- Set password para Mkoo (contraseña original del hash 9aaf5e77...)
-- ⚠️ REEMPLAZAR con la contraseña REAL antes de ejecutar
-- Si no la recuerda, use auth.admin.updateUserById desde el dashboard
UPDATE auth.users SET encrypted_password = crypt('CONTRASEÑA_REAL_MKOO', gen_salt('bf')) 
WHERE email = 'mkoo@corpac.internal';

-- 2b. JEOA
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  created_at, updated_at, confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated',
  'authenticated',
  'jeoa@corpac.internal',
  '',
  NOW(),
  NOW(), NOW(), '', '', '',
  '{"provider": "email", "providers": ["email"]}',
  '{"username": "JEOA", "nombre": "Jefe de Equipo de Operaciones", "abrev": "JEOA", "rol": "jeoa"}'
);

UPDATE auth.users SET encrypted_password = crypt('CONTRASEÑA_REAL_JEOA', gen_salt('bf'))
WHERE email = 'jeoa@corpac.internal';

-- 2c. ADMINISTRADOR
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  created_at, updated_at, confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated',
  'authenticated',
  'administrador@corpac.internal',
  '',
  NOW(),
  NOW(), NOW(), '', '', '',
  '{"provider": "email", "providers": ["email"]}',
  '{"username": "ADMINISTRADOR", "nombre": "Administrador", "abrev": "ADMIN", "rol": "jeoa", "tabs": ["miturno","dashboard","rol","cambios","solicitudes","log","reporte"]}'
);

-- Password 00000 (hash e7042ac7... = SHA-256 de "00000")
UPDATE auth.users SET encrypted_password = crypt('00000', gen_salt('bf'))
WHERE email = 'administrador@corpac.internal';

-- 2d. JEFATURA
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  created_at, updated_at, confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated',
  'authenticated',
  'jefatura@corpac.internal',
  '',
  NOW(),
  NOW(), NOW(), '', '', '',
  '{"provider": "email", "providers": ["email"]}',
  '{"username": "JEFATURA", "nombre": "Jefe de Equipo de Operaciones", "abrev": "JEFATURA", "rol": "jeoa", "tabs": ["miturno","dashboard","rol","cambios","solicitudes","log","reporte"]}'
);

UPDATE auth.users SET encrypted_password = crypt('00000', gen_salt('bf'))
WHERE email = 'jefatura@corpac.internal';

-- 2e. M. KOO (trabajador)
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  created_at, updated_at, confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated',
  'authenticated',
  'mkoo.worker@corpac.internal',
  '',
  NOW(),
  NOW(), NOW(), '', '', '',
  '{"provider": "email", "providers": ["email"]}',
  '{"username": "M. KOO", "nombre": "Marcos Roberto Koo Paz", "abrev": "M. KOO", "rol": "user"}'
);

-- ⚠️ REEMPLAZAR con la contraseña REAL
UPDATE auth.users SET encrypted_password = crypt('CONTRASEÑA_REAL_MKOO_WORKER', gen_salt('bf'))
WHERE email = 'mkoo.worker@corpac.internal';

-- 2f. J. VILCHEZ
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  created_at, updated_at, confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated',
  'authenticated',
  'jvilchez@corpac.internal',
  '',
  NOW(),
  NOW(), NOW(), '', '', '',
  '{"provider": "email", "providers": ["email"]}',
  '{"username": "J. VILCHEZ", "nombre": "Jacqueline C. Vílchez Aguirre", "abrev": "J. VILCHEZ", "rol": "user"}'
);

-- ⚠️ REEMPLAZAR con la contraseña REAL
UPDATE auth.users SET encrypted_password = crypt('CONTRASEÑA_REAL_JVILCHEZ', gen_salt('bf'))
WHERE email = 'jvilchez@corpac.internal';

-- 2g. R. CACHO
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  created_at, updated_at, confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated',
  'authenticated',
  'rcacho@corpac.internal',
  '',
  NOW(),
  NOW(), NOW(), '', '', '',
  '{"provider": "email", "providers": ["email"]}',
  '{"username": "R. CACHO", "nombre": "Ruswel M. Cacho Paredes", "abrev": "R. CACHO", "rol": "user"}'
);

-- ⚠️ REEMPLAZAR con la contraseña REAL
UPDATE auth.users SET encrypted_password = crypt('CONTRASEÑA_REAL_RCACHO', gen_salt('bf'))
WHERE email = 'rcacho@corpac.internal';

-- 2h. F. ASIAN
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  created_at, updated_at, confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated',
  'authenticated',
  'fasian@corpac.internal',
  '',
  NOW(),
  NOW(), NOW(), '', '', '',
  '{"provider": "email", "providers": ["email"]}',
  '{"username": "F. ASIAN", "nombre": "Frank Dave Asian Castro", "abrev": "F. ASIAN", "rol": "user"}'
);

-- ⚠️ REEMPLAZAR con la contraseña REAL
UPDATE auth.users SET encrypted_password = crypt('CONTRASEÑA_REAL_FASIAN', gen_salt('bf'))
WHERE email = 'fasian@corpac.internal';

-- 2i. F. CHUMPITAZ
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  created_at, updated_at, confirmation_token, email_change_token_new, recovery_token,
  raw_app_meta_data, raw_user_meta_data
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated',
  'authenticated',
  'fchumpitaz@corpac.internal',
  '',
  NOW(),
  NOW(), NOW(), '', '', '',
  '{"provider": "email", "providers": ["email"]}',
  '{"username": "F. CHUMPITAZ", "nombre": "Francessca Chumpitaz Court", "abrev": "F. CHUMPITAZ", "rol": "user"}'
);

-- ⚠️ REEMPLAZAR con la contraseña REAL
UPDATE auth.users SET encrypted_password = crypt('CONTRASEÑA_REAL_FCHUMPITAZ', gen_salt('bf'))
WHERE email = 'fchumpitaz@corpac.internal';

-- =====================================================
-- 3. CREAR PROFILES PARA LOS USUARIOS CREADOS
-- =====================================================
INSERT INTO public.profiles (id, username, nombre, abrev, rol, tabs, grupo_id)
SELECT 
  u.id,
  u.raw_user_meta_data->>'username',
  u.raw_user_meta_data->>'nombre',
  u.raw_user_meta_data->>'abrev',
  u.raw_user_meta_data->>'rol',
  -- Convert tabs string to array if exists
  CASE WHEN u.raw_user_meta_data->>'tabs' IS NOT NULL 
    THEN string_to_array(u.raw_user_meta_data->>'tabs', ',')
    ELSE NULL
  END,
  NULL
FROM auth.users u 
WHERE u.email LIKE '%@corpac.internal'
ON CONFLICT (id) DO NOTHING;

-- =====================================================
-- 4. FUNCIÓN: Auto-crear profile al registrar nuevo usuario
-- =====================================================
-- Esta función se ejecuta automáticamente cuando se crea
-- un usuario via signUp (para cuentas dinámicas de personal)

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

CREATE OR REPLACE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- =====================================================
-- 5. VERIFICACIÓN
-- =====================================================
-- Verificar que todos los usuarios se crearon correctamente:
SELECT u.email, p.username, p.nombre, p.rol 
FROM auth.users u 
JOIN public.profiles p ON p.id = u.id
WHERE u.email LIKE '%@corpac.internal'
ORDER BY p.rol, p.username;

-- ═══════════════════════════════════════════════════
-- NOTAS POST-MIGRACIÓN:
-- 
-- 1. Para cuentas dinámicas (personal nuevo), la app 
--    usará sb.auth.signUp() con email = username + @corpac.internal
--    El trigger on_auth_user_created crea el profile automáticamente.
--
-- 2. Para cambiar contraseñas de un usuario existente,
--    use Supabase Dashboard → Authentication → Users → 
--    seleccionar usuario → "Change password"
--    O use el nuevo flujo en la app con sb.auth.updateUser()
--
-- 3. IMPORTANTE: Desactivar "Confirm email" en 
--    Authentication → Settings para que signUp funcione
--    sin requerir confirmación por email (es una app interna).
--
-- 4. Configurar Rate Limiting en Authentication → Settings:
--    - Max login attempts: 5
--    - Time window: 60 seconds
-- ═══════════════════════════════════════════════════
