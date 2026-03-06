-- ============================================================================
-- POLITIQUES RLS - RÉFÉRENCE COMPLÈTE
-- ============================================================================
-- Ce fichier documente toutes les politiques RLS actuelles pour les tables
-- owners et clients. Ces politiques sont déjà appliquées dans la base de données.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- TABLE: owners
-- ----------------------------------------------------------------------------
-- RLS activé: OUI
-- Description: Stocke les profils des propriétaires de bateaux
-- ----------------------------------------------------------------------------

-- POLITIQUE SELECT: Tout le monde peut voir les profils propriétaires
CREATE POLICY "Anyone can view owner profiles"
  ON owners
  FOR SELECT
  TO public
  USING (true);

-- POLITIQUE INSERT: Les utilisateurs authentifiés peuvent créer leur profil
CREATE POLICY "Authenticated users can create their profile"
  ON owners
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = id);

-- POLITIQUE UPDATE: Les propriétaires peuvent modifier leur propre profil
CREATE POLICY "Owners can update own profile"
  ON owners
  FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- POLITIQUE UPDATE: Les super admins peuvent modifier tous les profils
CREATE POLICY "Super admins can update all owner profiles"
  ON owners
  FOR UPDATE
  TO authenticated
  USING (is_super_admin())
  WITH CHECK (is_super_admin());

-- ----------------------------------------------------------------------------
-- TABLE: clients
-- ----------------------------------------------------------------------------
-- RLS activé: OUI
-- Description: Stocke les profils des clients qui réservent des bateaux
-- ----------------------------------------------------------------------------

-- POLITIQUE SELECT: Les clients peuvent voir leur propre profil
CREATE POLICY "Clients can view own profile"
  ON clients
  FOR SELECT
  TO authenticated
  USING (auth.uid() = id);

-- POLITIQUE SELECT: Les super admins peuvent voir tous les clients
CREATE POLICY "Super admins can view all clients"
  ON clients
  FOR SELECT
  TO authenticated
  USING (is_super_admin());

-- POLITIQUE INSERT: Les clients peuvent créer leur propre profil
CREATE POLICY "Clients can insert own profile"
  ON clients
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = id);

-- POLITIQUE UPDATE: Les clients peuvent modifier leur propre profil
CREATE POLICY "Clients can update own profile"
  ON clients
  FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- POLITIQUE UPDATE: Les super admins peuvent modifier tous les clients
CREATE POLICY "Super admins can update all clients"
  ON clients
  FOR UPDATE
  TO authenticated
  USING (is_super_admin())
  WITH CHECK (is_super_admin());

-- ============================================================================
-- TRIGGERS
-- ============================================================================

-- TRIGGER 1: Synchronisation du rôle (BEFORE INSERT)
-- Copie le rôle de user_metadata vers app_metadata
CREATE TRIGGER on_auth_user_created_sync_role
  BEFORE INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION sync_user_role();

-- TRIGGER 2: Création automatique du profil (AFTER INSERT)
-- Crée automatiquement un profil owner ou client après l'inscription
CREATE TRIGGER on_auth_user_created_profile
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION create_user_profile();

-- ============================================================================
-- NOTES IMPORTANTES
-- ============================================================================
-- 1. Les triggers utilisent SECURITY DEFINER pour bypasser RLS lors de la
--    création automatique des profils
-- 2. Les politiques INSERT permettent aussi aux utilisateurs d'insérer
--    manuellement leur profil si nécessaire
-- 3. Le trigger create_user_profile() a une gestion d'erreurs complète pour
--    éviter les échecs d'inscription
-- 4. Le trigger sync_user_role() s'exécute AVANT pour que le rôle soit
--    disponible dans app_metadata pour create_user_profile()
-- ============================================================================
