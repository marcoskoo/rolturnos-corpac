-- ═══════════════════════════════════════════════════════════════
-- TABLAS ONLY — Sin crear usuarios por SQL
-- Los usuarios se crean manualmente desde Dashboard UI
-- ═══════════════════════════════════════════════════════════════

-- 1. estado_app
CREATE TABLE IF NOT EXISTS public.estado_app (
  id INTEGER PRIMARY KEY DEFAULT 1,
  data JSONB NOT NULL DEFAULT '{}',
  updated_at TIMESTAMPTZ DEFAULT NOW()
);
INSERT INTO public.estado_app (id, data) VALUES (1, '{}') ON CONFLICT (id) DO NOTHING;
ALTER TABLE public.estado_app ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Authenticated read estado" ON public.estado_app FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Authenticated write estado" ON public.estado_app FOR ALL USING (auth.role() = 'authenticated');

-- 2. profiles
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
CREATE POLICY "Users read own" ON public.profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Users update own" ON public.profiles FOR UPDATE USING (auth.uid() = id);
CREATE POLICY "Admin read all" ON public.profiles FOR SELECT USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.rol = 'admin'));
CREATE POLICY "Admin insert" ON public.profiles FOR INSERT WITH CHECK (auth.uid() = id OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.rol = 'admin'));
CREATE POLICY "Admin update all" ON public.profiles FOR UPDATE USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.rol = 'admin'));
CREATE POLICY "Admin delete" ON public.profiles FOR DELETE USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.rol = 'admin'));

-- 3. chat_messages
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
CREATE POLICY "Auth read chat" ON public.chat_messages FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Auth insert chat" ON public.chat_messages FOR INSERT WITH CHECK (auth.role() = 'authenticated');
CREATE POLICY "Own update chat" ON public.chat_messages FOR UPDATE USING (author_ini = (SELECT abrev FROM public.profiles WHERE id = auth.uid()));
CREATE POLICY "Own delete chat" ON public.chat_messages FOR DELETE USING (author_ini = (SELECT abrev FROM public.profiles WHERE id = auth.uid()));

-- 4. chat_reactions
CREATE TABLE IF NOT EXISTS public.chat_reactions (
  id BIGSERIAL PRIMARY KEY,
  msg_id TEXT NOT NULL,
  emoji TEXT NOT NULL,
  users TEXT[] NOT NULL DEFAULT '{}',
  updated_at TIMESTAMPTZ DEFAULT NOW()
);
ALTER TABLE public.chat_reactions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Read reactions" ON public.chat_reactions FOR SELECT USING (true);
CREATE POLICY "Auth insert reactions" ON public.chat_reactions FOR INSERT WITH CHECK (auth.role() = 'authenticated');
CREATE POLICY "Update reactions" ON public.chat_reactions FOR UPDATE USING (true);
CREATE POLICY "Delete reactions" ON public.chat_reactions FOR DELETE USING (true);

-- 5. Trigger auto-crear profile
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

-- 6. Realtime
ALTER PUBLICATION supabase_realtime ADD TABLE public.estado_app;
ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_reactions;
ALTER PUBLICATION supabase_realtime ADD TABLE public.profiles;
