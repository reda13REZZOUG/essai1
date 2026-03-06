-- ============================================================================
-- SCRIPT SQL COMPLET - SYSTÈME DE LOCATION DE BATEAUX
-- ============================================================================
-- IMPORTANT: Exécutez ce script en entier dans l'éditeur SQL de Supabase
-- ============================================================================

-- ============================================================================
-- ÉTAPE 1: SUPPRESSION DES TABLES EXISTANTES (si nécessaire)
-- ============================================================================
-- Décommentez cette section si vous voulez repartir de zéro
/*
DROP TABLE IF EXISTS page_visits CASCADE;
DROP TABLE IF EXISTS notifications CASCADE;
DROP TABLE IF EXISTS favorites CASCADE;
DROP TABLE IF EXISTS reviews CASCADE;
DROP TABLE IF EXISTS suspicious_messages CASCADE;
DROP TABLE IF EXISTS conversation_messages CASCADE;
DROP TABLE IF EXISTS messages CASCADE;
DROP TABLE IF EXISTS conversations CASCADE;
DROP TABLE IF EXISTS bookings CASCADE;
DROP TABLE IF EXISTS boat_documents CASCADE;
DROP TABLE IF EXISTS blocked_dates CASCADE;
DROP TABLE IF EXISTS boats CASCADE;
DROP TABLE IF EXISTS clients CASCADE;
DROP TABLE IF EXISTS owners CASCADE;
*/

-- ============================================================================
-- ÉTAPE 2: CRÉATION DES TABLES UTILISATEURS
-- ============================================================================

CREATE TABLE IF NOT EXISTS owners (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL CHECK (full_name != ''),
  email text NOT NULL UNIQUE CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
  phone text,
  company_name text,
  profile_photo_url text,
  age integer CHECK (age > 0 AND age < 150),
  address text,
  marital_status text,
  bio text,
  is_admin boolean DEFAULT false NOT NULL,
  identity_document_url text,
  identity_verified boolean DEFAULT false,
  phone_verified boolean DEFAULT false,
  phone_verification_code text,
  phone_verification_expires_at timestamptz,
  terms_accepted boolean DEFAULT false NOT NULL,
  privacy_accepted boolean DEFAULT false NOT NULL,
  last_seen timestamptz,
  is_online boolean DEFAULT false,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE owners ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS clients (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email text UNIQUE NOT NULL CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
  full_name text NOT NULL CHECK (full_name != ''),
  profile_photo_url text,
  age integer CHECK (age > 0 AND age < 150),
  address text,
  marital_status text,
  phone text,
  bio text,
  boat_license_url text,
  license_verified boolean DEFAULT false,
  phone_verified boolean DEFAULT false,
  phone_verification_code text,
  phone_verification_expires_at timestamptz,
  terms_accepted boolean DEFAULT false NOT NULL,
  privacy_accepted boolean DEFAULT false NOT NULL,
  last_seen timestamptz,
  is_online boolean DEFAULT false,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE clients ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- ÉTAPE 3: CRÉATION DES TABLES BATEAUX
-- ============================================================================

CREATE TABLE IF NOT EXISTS boats (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (name != ''),
  description text NOT NULL,
  boat_type text NOT NULL,
  brand text,
  model text,
  year integer CHECK (year > 1900 AND year <= EXTRACT(YEAR FROM NOW())),
  length numeric CHECK (length > 0),
  engine_power text,
  capacity integer DEFAULT 2 CHECK (capacity > 0),
  cabins integer DEFAULT 0 CHECK (cabins >= 0),
  fuel_type text,
  fuel_policy text DEFAULT 'Plein fait, à rendre au plein',
  max_speed text,
  location text NOT NULL,
  marina_name text,
  departure_point text,
  meeting_instructions text,
  equipment jsonb DEFAULT '[]'::jsonb,
  extras jsonb DEFAULT '[]'::jsonb,
  requires_license boolean DEFAULT false,
  has_skipper boolean DEFAULT false,
  flexible_hours boolean DEFAULT true,
  price_per_day numeric NOT NULL CHECK (price_per_day >= 0),
  deposit numeric DEFAULT 0 CHECK (deposit >= 0),
  is_published boolean DEFAULT true,
  status text DEFAULT 'approved' CHECK (status IN ('pending', 'approved', 'rejected')),
  rejection_reason text,
  auto_cancel_bad_weather boolean DEFAULT false,
  cancellation_policy text,
  insurance_info text,
  boat_rules text,
  required_documents text,
  owner_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  owner_name text,
  owner_email text,
  image_url text,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE boats ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS blocked_dates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  boat_id uuid NOT NULL REFERENCES boats(id) ON DELETE CASCADE,
  owner_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  start_date date NOT NULL,
  end_date date NOT NULL,
  reason text DEFAULT 'Maintenance',
  created_at timestamptz DEFAULT now() NOT NULL,
  CHECK (end_date >= start_date)
);

ALTER TABLE blocked_dates ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS boat_documents (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  boat_id uuid NOT NULL REFERENCES boats(id) ON DELETE CASCADE,
  owner_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  document_type text NOT NULL CHECK (document_type IN ('francisation', 'insurance', 'contract', 'other')),
  file_path text NOT NULL,
  file_name text NOT NULL,
  uploaded_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE boat_documents ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- ÉTAPE 4: CRÉATION DES TABLES RÉSERVATIONS
-- ============================================================================

CREATE TABLE IF NOT EXISTS bookings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  boat_id uuid NOT NULL REFERENCES boats(id) ON DELETE CASCADE,
  client_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  start_date date NOT NULL,
  end_date date NOT NULL,
  start_time time,
  end_time time,
  total_price numeric NOT NULL CHECK (total_price >= 0),
  status text DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'completed', 'cancelled')),
  cancellation_reason text,
  checked_in_at timestamptz,
  checked_out_at timestamptz,
  deposit_status text DEFAULT 'pending' CHECK (deposit_status IN ('pending', 'held', 'released', 'charged')),
  deposit_amount numeric DEFAULT 0 CHECK (deposit_amount >= 0),
  deposit_held_at timestamptz,
  deposit_released_at timestamptz,
  stripe_payment_intent_id text,
  stripe_deposit_payment_intent_id text,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL,
  CHECK (end_date >= start_date)
);

ALTER TABLE bookings ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- ÉTAPE 5: CRÉATION DES TABLES MESSAGERIE
-- ============================================================================

CREATE TABLE IF NOT EXISTS conversations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  boat_id uuid NOT NULL REFERENCES boats(id) ON DELETE CASCADE,
  client_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  owner_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  last_message_at timestamptz DEFAULT now(),
  created_at timestamptz DEFAULT now() NOT NULL,
  UNIQUE(boat_id, client_id)
);

ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS conversation_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id uuid NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  sender_type text NOT NULL CHECK (sender_type IN ('client', 'owner')),
  message text NOT NULL CHECK (message != ''),
  is_read boolean DEFAULT false,
  created_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE conversation_messages ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  sender_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  receiver_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  boat_id uuid REFERENCES boats(id) ON DELETE SET NULL,
  subject text,
  message text NOT NULL,
  is_read boolean DEFAULT false,
  created_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS suspicious_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  message_id uuid REFERENCES conversation_messages(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  flagged_content text NOT NULL,
  reason text NOT NULL,
  created_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE suspicious_messages ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- ÉTAPE 6: CRÉATION DES TABLES AVIS ET FAVORIS
-- ============================================================================

CREATE TABLE IF NOT EXISTS reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id uuid REFERENCES bookings(id) ON DELETE CASCADE,
  boat_id uuid NOT NULL REFERENCES boats(id) ON DELETE CASCADE,
  reviewer_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  reviewee_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  reviewer_type text NOT NULL CHECK (reviewer_type IN ('client', 'owner')),
  rating integer NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment text,
  created_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS favorites (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  boat_id uuid NOT NULL REFERENCES boats(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now() NOT NULL,
  UNIQUE(client_id, boat_id)
);

ALTER TABLE favorites ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- ÉTAPE 7: CRÉATION DES TABLES NOTIFICATIONS ET ANALYTICS
-- ============================================================================

CREATE TABLE IF NOT EXISTS notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  type text NOT NULL,
  title text NOT NULL,
  message text NOT NULL,
  link text,
  is_read boolean DEFAULT false,
  created_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS page_visits (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  visitor_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  page_path text NOT NULL,
  referrer text,
  user_agent text,
  ip_address inet,
  country text,
  city text,
  device_type text,
  browser text,
  created_at timestamptz DEFAULT now() NOT NULL
);

ALTER TABLE page_visits ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- ÉTAPE 8: CRÉATION DES INDEX
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_messages_receiver_id ON messages(receiver_id);
CREATE INDEX IF NOT EXISTS idx_messages_sender_id ON messages(sender_id);
CREATE INDEX IF NOT EXISTS idx_boats_status ON boats(status);
CREATE INDEX IF NOT EXISTS idx_boats_owner_id ON boats(owner_id);
CREATE INDEX IF NOT EXISTS idx_bookings_boat_id ON bookings(boat_id);
CREATE INDEX IF NOT EXISTS idx_bookings_client_id ON bookings(client_id);
CREATE INDEX IF NOT EXISTS idx_bookings_dates ON bookings(start_date, end_date);
CREATE INDEX IF NOT EXISTS idx_conversation_messages_conversation_id ON conversation_messages(conversation_id);
CREATE INDEX IF NOT EXISTS idx_blocked_dates_boat_id ON blocked_dates(boat_id);
CREATE INDEX IF NOT EXISTS idx_blocked_dates_date_range ON blocked_dates(start_date, end_date);
CREATE INDEX IF NOT EXISTS idx_reviews_boat_id ON reviews(boat_id);
CREATE INDEX IF NOT EXISTS idx_favorites_client_boat ON favorites(client_id, boat_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_conversations_client_id ON conversations(client_id);
CREATE INDEX IF NOT EXISTS idx_conversations_owner_id ON conversations(owner_id);

-- ============================================================================
-- ÉTAPE 9: POLITIQUES RLS - OWNERS
-- ============================================================================

DROP POLICY IF EXISTS "owners_select_optimized" ON owners;
CREATE POLICY "owners_select_optimized" ON owners
  FOR SELECT
  USING (
    id = auth.uid()
    OR is_admin = true
    OR EXISTS (
      SELECT 1 FROM boats b
      WHERE b.owner_id = owners.id
      AND b.is_published = true
    )
  );

DROP POLICY IF EXISTS "Authenticated users can create their profile" ON owners;
CREATE POLICY "Authenticated users can create their profile"
  ON owners FOR INSERT
  TO authenticated
  WITH CHECK (
    auth.uid() = id AND
    full_name IS NOT NULL AND full_name != '' AND
    email IS NOT NULL AND email != ''
  );

DROP POLICY IF EXISTS "Owners can update own profile" ON owners;
CREATE POLICY "Owners can update own profile"
  ON owners FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (
    auth.uid() = id AND
    full_name IS NOT NULL AND full_name != '' AND
    email IS NOT NULL AND email != ''
  );

-- ============================================================================
-- ÉTAPE 10: POLITIQUES RLS - CLIENTS
-- ============================================================================

DROP POLICY IF EXISTS "Clients can view own profile" ON clients;
CREATE POLICY "Clients can view own profile"
  ON clients FOR SELECT
  TO authenticated
  USING (auth.uid() = id);

DROP POLICY IF EXISTS "Clients can insert own profile" ON clients;
CREATE POLICY "Clients can insert own profile"
  ON clients FOR INSERT
  TO authenticated
  WITH CHECK (
    auth.uid() = id
    AND email IS NOT NULL
    AND email != ''
    AND full_name IS NOT NULL
    AND full_name != ''
  );

DROP POLICY IF EXISTS "Clients can update own profile" ON clients;
CREATE POLICY "Clients can update own profile"
  ON clients FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (
    auth.uid() = id
    AND email IS NOT NULL
    AND email != ''
    AND full_name IS NOT NULL
    AND full_name != ''
  );

-- ============================================================================
-- ÉTAPE 11: POLITIQUES RLS - BOATS
-- ============================================================================

DROP POLICY IF EXISTS "boats_select_public_or_owned" ON boats;
CREATE POLICY "boats_select_public_or_owned" ON boats
  FOR SELECT
  TO authenticated
  USING (
    (is_published = true AND status = 'approved')
    OR owner_id = auth.uid()
  );

DROP POLICY IF EXISTS "Owners can create their own boats" ON boats;
CREATE POLICY "Owners can create their own boats"
  ON boats FOR INSERT
  TO authenticated
  WITH CHECK (owner_id = auth.uid());

DROP POLICY IF EXISTS "Owners can update their own boats" ON boats;
CREATE POLICY "Owners can update their own boats"
  ON boats FOR UPDATE
  TO authenticated
  USING (owner_id = auth.uid())
  WITH CHECK (owner_id = auth.uid());

DROP POLICY IF EXISTS "Owners can delete their own boats" ON boats;
CREATE POLICY "Owners can delete their own boats"
  ON boats FOR DELETE
  TO authenticated
  USING (owner_id = auth.uid());

-- ============================================================================
-- ÉTAPE 12: POLITIQUES RLS - BOOKINGS
-- ============================================================================

DROP POLICY IF EXISTS "bookings_insert_authenticated" ON bookings;
CREATE POLICY "bookings_insert_authenticated" ON bookings
  FOR INSERT
  TO authenticated
  WITH CHECK (
    client_id IN (
      SELECT id FROM clients WHERE id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "bookings_select_related" ON bookings;
CREATE POLICY "bookings_select_related" ON bookings
  FOR SELECT
  TO authenticated
  USING (
    client_id = auth.uid()
    OR boat_id IN (
      SELECT id FROM boats WHERE owner_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "bookings_update_client_checkin" ON bookings;
CREATE POLICY "bookings_update_client_checkin" ON bookings
  FOR UPDATE
  TO authenticated
  USING (client_id = auth.uid())
  WITH CHECK (client_id = auth.uid());

DROP POLICY IF EXISTS "bookings_update_owner_status" ON bookings;
CREATE POLICY "bookings_update_owner_status" ON bookings
  FOR UPDATE
  TO authenticated
  USING (
    boat_id IN (
      SELECT id FROM boats WHERE owner_id = auth.uid()
    )
  )
  WITH CHECK (
    boat_id IN (
      SELECT id FROM boats WHERE owner_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "Admins can manage all bookings" ON bookings;
CREATE POLICY "Admins can manage all bookings" ON bookings
  FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM owners WHERE id = auth.uid() AND is_admin = true
    )
  );

-- ============================================================================
-- ÉTAPE 13: POLITIQUES RLS - MESSAGES
-- ============================================================================

DROP POLICY IF EXISTS "messages_select_participants" ON messages;
CREATE POLICY "messages_select_participants" ON messages
  FOR SELECT
  TO authenticated
  USING (
    sender_id = auth.uid()
    OR receiver_id = auth.uid()
  );

DROP POLICY IF EXISTS "messages_insert_sender" ON messages;
CREATE POLICY "messages_insert_sender" ON messages
  FOR INSERT
  TO authenticated
  WITH CHECK (sender_id = auth.uid());

-- ============================================================================
-- ÉTAPE 14: POLITIQUES RLS - CONVERSATIONS
-- ============================================================================

DROP POLICY IF EXISTS "Clients can view their conversations" ON conversations;
CREATE POLICY "Clients can view their conversations"
  ON conversations FOR SELECT
  TO authenticated
  USING (client_id = auth.uid());

DROP POLICY IF EXISTS "Owners can view conversations for their boats" ON conversations;
CREATE POLICY "Owners can view conversations for their boats"
  ON conversations FOR SELECT
  TO authenticated
  USING (owner_id = auth.uid());

DROP POLICY IF EXISTS "Clients can create conversations" ON conversations;
CREATE POLICY "Clients can create conversations"
  ON conversations FOR INSERT
  TO authenticated
  WITH CHECK (
    client_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM boats
      WHERE boats.id = conversations.boat_id
      AND boats.status = 'approved'
      AND boats.is_published = true
    )
  );

DROP POLICY IF EXISTS "System can update last_message_at" ON conversations;
CREATE POLICY "System can update last_message_at"
  ON conversations FOR UPDATE
  TO authenticated
  USING (client_id = auth.uid() OR owner_id = auth.uid())
  WITH CHECK (client_id = auth.uid() OR owner_id = auth.uid());

-- ============================================================================
-- ÉTAPE 15: POLITIQUES RLS - CONVERSATION_MESSAGES
-- ============================================================================

DROP POLICY IF EXISTS "Users can view messages in their conversations" ON conversation_messages;
CREATE POLICY "Users can view messages in their conversations"
  ON conversation_messages FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM conversations
      WHERE conversations.id = conversation_messages.conversation_id
      AND (conversations.client_id = auth.uid() OR conversations.owner_id = auth.uid())
    )
  );

DROP POLICY IF EXISTS "Clients can send messages in their conversations" ON conversation_messages;
CREATE POLICY "Clients can send messages in their conversations"
  ON conversation_messages FOR INSERT
  TO authenticated
  WITH CHECK (
    sender_id = auth.uid()
    AND sender_type = 'client'
    AND EXISTS (
      SELECT 1 FROM conversations
      WHERE conversations.id = conversation_messages.conversation_id
      AND conversations.client_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "Owners can send messages in their boat conversations" ON conversation_messages;
CREATE POLICY "Owners can send messages in their boat conversations"
  ON conversation_messages FOR INSERT
  TO authenticated
  WITH CHECK (
    sender_id = auth.uid()
    AND sender_type = 'owner'
    AND EXISTS (
      SELECT 1 FROM conversations
      WHERE conversations.id = conversation_messages.conversation_id
      AND conversations.owner_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "conversation_messages_update_sender" ON conversation_messages;
CREATE POLICY "conversation_messages_update_sender" ON conversation_messages
  FOR UPDATE
  TO authenticated
  USING (sender_id = auth.uid() AND created_at > NOW() - INTERVAL '5 minutes')
  WITH CHECK (sender_id = auth.uid());

DROP POLICY IF EXISTS "conversation_messages_update_receiver_read" ON conversation_messages;
CREATE POLICY "conversation_messages_update_receiver_read" ON conversation_messages
  FOR UPDATE
  TO authenticated
  USING (
    conversation_id IN (
      SELECT id FROM conversations
      WHERE client_id = auth.uid() OR owner_id = auth.uid()
    )
  )
  WITH CHECK (is_read = true);

-- ============================================================================
-- ÉTAPE 16: POLITIQUES RLS - AUTRES TABLES
-- ============================================================================

-- BLOCKED_DATES
DROP POLICY IF EXISTS "Owners can view their blocked dates" ON blocked_dates;
CREATE POLICY "Owners can view their blocked dates"
  ON blocked_dates FOR SELECT
  TO authenticated
  USING (owner_id = auth.uid());

DROP POLICY IF EXISTS "Anyone can view blocked dates for public boats" ON blocked_dates;
CREATE POLICY "Anyone can view blocked dates for public boats"
  ON blocked_dates FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM boats
      WHERE boats.id = blocked_dates.boat_id
      AND boats.status = 'approved'
      AND boats.is_published = true
    )
  );

DROP POLICY IF EXISTS "Owners can create blocked dates" ON blocked_dates;
CREATE POLICY "Owners can create blocked dates"
  ON blocked_dates FOR INSERT
  TO authenticated
  WITH CHECK (
    owner_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM boats
      WHERE boats.id = blocked_dates.boat_id
      AND boats.owner_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "Owners can delete their blocked dates" ON blocked_dates;
CREATE POLICY "Owners can delete their blocked dates"
  ON blocked_dates FOR DELETE
  TO authenticated
  USING (owner_id = auth.uid());

-- BOAT_DOCUMENTS
DROP POLICY IF EXISTS "Owners can view their boat documents" ON boat_documents;
CREATE POLICY "Owners can view their boat documents"
  ON boat_documents FOR SELECT
  TO authenticated
  USING (owner_id = auth.uid());

DROP POLICY IF EXISTS "Owners can upload boat documents" ON boat_documents;
CREATE POLICY "Owners can upload boat documents"
  ON boat_documents FOR INSERT
  TO authenticated
  WITH CHECK (
    owner_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM boats
      WHERE boats.id = boat_documents.boat_id
      AND boats.owner_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "Owners can delete their boat documents" ON boat_documents;
CREATE POLICY "Owners can delete their boat documents"
  ON boat_documents FOR DELETE
  TO authenticated
  USING (owner_id = auth.uid());

-- REVIEWS
DROP POLICY IF EXISTS "Anyone can view reviews" ON reviews;
CREATE POLICY "Anyone can view reviews"
  ON reviews FOR SELECT
  USING (true);

DROP POLICY IF EXISTS "Users can create reviews for their bookings" ON reviews;
CREATE POLICY "Users can create reviews for their bookings"
  ON reviews FOR INSERT
  TO authenticated
  WITH CHECK (
    reviewer_id = auth.uid()
    AND (
      (reviewer_type = 'client' AND EXISTS (
        SELECT 1 FROM bookings
        WHERE bookings.id = reviews.booking_id
        AND bookings.client_id = auth.uid()
        AND bookings.status = 'completed'
      ))
      OR
      (reviewer_type = 'owner' AND EXISTS (
        SELECT 1 FROM bookings
        JOIN boats ON boats.id = bookings.boat_id
        WHERE bookings.id = reviews.booking_id
        AND boats.owner_id = auth.uid()
        AND bookings.status = 'completed'
      ))
    )
  );

-- FAVORITES
DROP POLICY IF EXISTS "Clients can view their favorites" ON favorites;
CREATE POLICY "Clients can view their favorites"
  ON favorites FOR SELECT
  TO authenticated
  USING (client_id = auth.uid());

DROP POLICY IF EXISTS "Clients can add favorites" ON favorites;
CREATE POLICY "Clients can add favorites"
  ON favorites FOR INSERT
  TO authenticated
  WITH CHECK (client_id = auth.uid());

DROP POLICY IF EXISTS "Clients can remove favorites" ON favorites;
CREATE POLICY "Clients can remove favorites"
  ON favorites FOR DELETE
  TO authenticated
  USING (client_id = auth.uid());

-- NOTIFICATIONS
DROP POLICY IF EXISTS "Users can view their notifications" ON notifications;
CREATE POLICY "Users can view their notifications"
  ON notifications FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());

DROP POLICY IF EXISTS "Users can update their notifications" ON notifications;
CREATE POLICY "Users can update their notifications"
  ON notifications FOR UPDATE
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS "System can create notifications" ON notifications;
CREATE POLICY "System can create notifications"
  ON notifications FOR INSERT
  TO authenticated
  WITH CHECK (true);

-- PAGE_VISITS
DROP POLICY IF EXISTS "Anyone can create page visits" ON page_visits;
CREATE POLICY "Anyone can create page visits"
  ON page_visits FOR INSERT
  WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can view page visits" ON page_visits;
CREATE POLICY "Admins can view page visits"
  ON page_visits FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM owners WHERE id = auth.uid() AND is_admin = true
    )
  );

-- SUSPICIOUS_MESSAGES
DROP POLICY IF EXISTS "Admins can view suspicious messages" ON suspicious_messages;
CREATE POLICY "Admins can view suspicious messages"
  ON suspicious_messages FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM owners WHERE id = auth.uid() AND is_admin = true
    )
  );

DROP POLICY IF EXISTS "System can flag suspicious messages" ON suspicious_messages;
CREATE POLICY "System can flag suspicious messages"
  ON suspicious_messages FOR INSERT
  WITH CHECK (true);

-- ============================================================================
-- ÉTAPE 17: FONCTIONS ET TRIGGERS
-- ============================================================================

-- Fonction: Synchroniser les rôles utilisateur
CREATE OR REPLACE FUNCTION sync_user_role()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.raw_user_meta_data ? 'role' THEN
    NEW.raw_app_metadata = jsonb_set(
      COALESCE(NEW.raw_app_metadata, '{}'::jsonb),
      '{role}',
      NEW.raw_user_meta_data->'role'
    );
  ELSE
    NEW.raw_app_metadata = jsonb_set(
      COALESCE(NEW.raw_app_metadata, '{}'::jsonb),
      '{role}',
      '"client"'::jsonb
    );
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created_sync_role ON auth.users;
CREATE TRIGGER on_auth_user_created_sync_role
  BEFORE INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION sync_user_role();

-- Fonction: Créer le profil utilisateur automatiquement
CREATE OR REPLACE FUNCTION create_user_profile()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  user_role text;
  user_full_name text;
BEGIN
  user_role := COALESCE(
    NEW.raw_app_metadata->>'role',
    NEW.raw_user_meta_data->>'role',
    'client'
  );

  user_full_name := COALESCE(
    NEW.raw_user_meta_data->>'full_name',
    'User'
  );

  IF user_role = 'owner' THEN
    INSERT INTO owners (id, email, full_name, phone)
    VALUES (
      NEW.id,
      NEW.email,
      user_full_name,
      NEW.phone
    )
    ON CONFLICT (id) DO NOTHING;

  ELSIF user_role = 'client' THEN
    INSERT INTO clients (id, email, full_name, phone)
    VALUES (
      NEW.id,
      NEW.email,
      user_full_name,
      NEW.phone
    )
    ON CONFLICT (id) DO NOTHING;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created_profile ON auth.users;
CREATE TRIGGER on_auth_user_created_profile
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION create_user_profile();

-- Fonction: Mettre à jour last_message_at dans conversations
CREATE OR REPLACE FUNCTION update_conversation_last_message()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE conversations
  SET last_message_at = NEW.created_at
  WHERE id = NEW.conversation_id;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trigger_update_conversation_last_message ON conversation_messages;
CREATE TRIGGER trigger_update_conversation_last_message
  AFTER INSERT ON conversation_messages
  FOR EACH ROW
  EXECUTE FUNCTION update_conversation_last_message();

-- Fonction: Mettre à jour updated_at pour owners
CREATE OR REPLACE FUNCTION update_owners_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS update_owners_updated_at ON owners;
CREATE TRIGGER update_owners_updated_at
  BEFORE UPDATE ON owners
  FOR EACH ROW
  EXECUTE FUNCTION update_owners_updated_at();

-- Fonction: Mettre à jour updated_at pour clients
CREATE OR REPLACE FUNCTION update_clients_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS update_clients_updated_at ON clients;
CREATE TRIGGER update_clients_updated_at
  BEFORE UPDATE ON clients
  FOR EACH ROW
  EXECUTE FUNCTION update_clients_updated_at();

-- Fonction: Mettre à jour updated_at pour boats
CREATE OR REPLACE FUNCTION update_boats_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trigger_update_boats_updated_at ON boats;
CREATE TRIGGER trigger_update_boats_updated_at
  BEFORE UPDATE ON boats
  FOR EACH ROW
  EXECUTE FUNCTION update_boats_updated_at();

-- Fonction: Mettre à jour updated_at pour bookings
CREATE OR REPLACE FUNCTION update_bookings_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trigger_update_bookings_updated_at ON bookings;
CREATE TRIGGER trigger_update_bookings_updated_at
  BEFORE UPDATE ON bookings
  FOR EACH ROW
  EXECUTE FUNCTION update_bookings_updated_at();

-- Fonction: Compter les favoris par bateau
DROP FUNCTION IF EXISTS get_boat_favorite_count(uuid);
CREATE FUNCTION get_boat_favorite_count(boat_uuid uuid)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
STABLE
AS $$
BEGIN
  RETURN (SELECT COUNT(*)::integer FROM favorites WHERE boat_id = boat_uuid);
END;
$$;

-- ============================================================================
-- ÉTAPE 18: ACTIVER REALTIME
-- ============================================================================

DO $$
BEGIN
  -- Vérifie si la table existe déjà dans la publication
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
    AND schemaname = 'public'
    AND tablename = 'bookings'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE bookings;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
    AND schemaname = 'public'
    AND tablename = 'conversation_messages'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE conversation_messages;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
    AND schemaname = 'public'
    AND tablename = 'notifications'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE notifications;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
    AND schemaname = 'public'
    AND tablename = 'owners'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE owners;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
    AND schemaname = 'public'
    AND tablename = 'clients'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE clients;
  END IF;
END $$;

-- ============================================================================
-- FIN DU SCRIPT - INSTALLATION TERMINÉE
-- ============================================================================
