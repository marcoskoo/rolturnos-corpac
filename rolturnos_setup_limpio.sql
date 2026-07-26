-- ═══════════════════════════════════════════════════════════════
-- SETUP LIMPIO — Drop + Recreate todo
-- Ejecutar en SQL Editor del proyecto rolturnos-corpac
-- ═══════════════════════════════════════════════════════════════

-- =====================================================
-- LIMPIAR: Drop policies existentes primero
-- =====================================================
DROP POLICY IF EXISTS "Authenticated read estado_app" ON public.estado_app;
DROP POLICY IF EXISTS "Authenticated write estado_app" ON public.estado_app;
DROP POLICY IF EXISTS "Authenticated read estado" ON public.estado_app;
DROP POLICY IF EXISTS "Authenticated write estado" ON public.estado_app;
DROP POLICY IF EXISTS "Users can read own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users read own" ON public.profiles;
DROP POLICY IF EXISTS "Users update own" ON public.profiles;
DROP POLICY IF EXISTS "Admin can read all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admin can insert profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admin can update all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admin can delete profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admin read all" ON public.profiles;
DROP POLICY IF EXISTS "Admin insert" ON public.profiles;
DROP POLICY IF EXISTS "Admin update all" ON public.profiles;
DROP POLICY IF EXISTS "Admin delete" ON public.profiles;
DROP POLICY IF EXISTS "Authenticated users can read chat_messages" ON public.chat_messages;
DROP POLICY IF EXISTS "Authenticated users can insert chat_messages" ON public.chat_messages;
DROP POLICY IF EXISTS "Users can update own messages" ON public.chat_messages;
DROP POLICY IF EXISTS "Users can delete own messages" ON public.chat_messages;
DROP POLICY IF EXISTS "Authenticated read chat" ON public.chat_messages;
DROP POLICY IF EXISTS "Authenticated insert chat" ON public.chat_messages;
DROP POLICY IF EXISTS "Own update chat" ON public.chat_messages;
DROP POLICY IF EXISTS "Own delete chat" ON public.chat_messages;
DROP POLICY IF EXISTS "Anyone can read reactions" ON public.chat_reactions;
DROP POLICY IF EXISTS "Authenticated users can insert reactions" ON public.chat_reactions;
DROP POLICY IF EXISTS "Anyone can update reactions" ON public.chat_reactions;
DROP POLICY IF EXISTS "Anyone can delete reactions" ON public.chat_reactions;
DROP POLICY IF EXISTS "Read reactions" ON public.chat_reactions;
DROP POLICY IF EXISTS "Auth insert reactions" ON public.chat_reactions;
DROP POLICY IF EXISTS "Update reactions" ON public.chat_reactions;
DROP POLICY IF EXISTS "Delete reactions" ON public.chat_reactions;

-- =====================================================
-- 1. estado_app
-- =====================================================
CREATE TABLE IF NOT EXISTS public.estado_app (
  id INTEGER PRIMARY KEY DEFAULT 1,
  data JSONB NOT NULL DEFAULT '{}',
  updated_at TIMESTAMPTZ DEFAULT NOW()
);
INSERT INTO public.estado_app (id, data) VALUES (1, '{}') ON CONFLICT (id) DO NOTHING;
ALTER TABLE public.estado_app ENABLE ROW LEVEL SECURITY;
CREATE POLICY "estado_read" ON public.estado_app FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "estado_write" ON public.estado_app FOR ALL USING (auth.role() = 'authenticated');

-- =====================================================
-- 2. profiles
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
CREATE POLICY "profiles_self_read" ON public.profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "profiles_self_update" ON public.profiles FOR UPDATE USING (auth.uid() = id);
CREATE POLICY "profiles_admin_read" ON public.profiles FOR SELECT USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.rol = 'admin'));
CREATE POLICY "profiles_admin_insert" ON public.profiles FOR INSERT WITH CHECK (auth.uid() = id OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.rol = 'admin'));
CREATE POLICY "profiles_admin_update" ON public.profiles FOR UPDATE USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.rol = 'admin'));
CREATE POLICY "profiles_admin_delete" ON public.profiles FOR DELETE USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.rol = 'admin'));

-- =====================================================
-- 3. chat_messages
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
CREATE POLICY "chat_read" ON public.chat_messages FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "chat_insert" ON public.chat_messages FOR INSERT WITH CHECK (auth.role() = 'authenticated');
CREATE POLICY "chat_own_update" ON public.chat_messages FOR UPDATE USING (author_ini = (SELECT abrev FROM public.profiles WHERE id = auth.uid()));
CREATE POLICY "chat_own_delete" ON public.chat_messages FOR DELETE USING (author_ini = (SELECT abrev FROM public.profiles WHERE id = auth.uid()));

-- =====================================================
-- 4. chat_reactions
-- =====================================================
CREATE TABLE IF NOT EXISTS public.chat_reactions (
  id BIGSERIAL PRIMARY KEY,
  msg_id TEXT NOT NULL,
  emoji TEXT NOT NULL,
  users TEXT[] NOT NULL DEFAULT '{}',
  updated_at TIMESTAMPTZ DEFAULT NOW()
);
ALTER TABLE public.chat_reactions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "reactions_read" ON public.chat_reactions FOR SELECT USING (true);
CREATE POLICY "reactions_insert" ON public.chat_reactions FOR INSERT WITH CHECK (auth.role() = 'authenticated');
CREATE POLICY "reactions_update" ON public.chat_reactions FOR UPDATE USING (true);
CREATE POLICY "reactions_delete" ON public.chat_reactions FOR DELETE USING (true);

-- =====================================================
-- 5. Trigger auto-crear profile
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
-- 6. Realtime
-- =====================================================
ALTER PUBLICATION supabase_realtime ADD TABLE public.estado_app;
ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_reactions;
ALTER PUBLICATION supabase_realtime ADD TABLE public.profiles;
