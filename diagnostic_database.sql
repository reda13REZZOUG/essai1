-- ============================================================================
-- DIAGNOSTIC COMPLET DE LA BASE DE DONNÉES
-- ============================================================================
-- Exécutez ce script dans Supabase SQL Editor pour diagnostiquer les problèmes
-- ============================================================================

-- 1. LISTE DE TOUTES LES TABLES
SELECT
    '=== TABLES EXISTANTES ===' as section,
    '' as info;

SELECT
    schemaname as schema,
    tablename as table_name,
    tableowner as owner
FROM pg_tables
WHERE schemaname IN ('public', 'auth')
ORDER BY schemaname, tablename;

-- 2. STRUCTURE DE LA TABLE CLIENTS
SELECT
    '=== STRUCTURE TABLE CLIENTS ===' as section,
    '' as info;

SELECT
    column_name,
    data_type,
    column_default,
    is_nullable,
    character_maximum_length
FROM information_schema.columns
WHERE table_schema = 'public'
AND table_name = 'clients'
ORDER BY ordinal_position;

-- 3. STRUCTURE DE LA TABLE OWNERS
SELECT
    '=== STRUCTURE TABLE OWNERS ===' as section,
    '' as info;

SELECT
    column_name,
    data_type,
    column_default,
    is_nullable,
    character_maximum_length
FROM information_schema.columns
WHERE table_schema = 'public'
AND table_name = 'owners'
ORDER BY ordinal_position;

-- 4. CONTRAINTES SUR CLIENTS
SELECT
    '=== CONTRAINTES CLIENTS ===' as section,
    '' as info;

SELECT
    conname as constraint_name,
    contype as constraint_type,
    pg_get_constraintdef(c.oid) as definition
FROM pg_constraint c
JOIN pg_namespace n ON n.oid = c.connamespace
WHERE n.nspname = 'public'
AND conrelid = 'public.clients'::regclass;

-- 5. CONTRAINTES SUR OWNERS
SELECT
    '=== CONTRAINTES OWNERS ===' as section,
    '' as info;

SELECT
    conname as constraint_name,
    contype as constraint_type,
    pg_get_constraintdef(c.oid) as definition
FROM pg_constraint c
JOIN pg_namespace n ON n.oid = c.connamespace
WHERE n.nspname = 'public'
AND conrelid = 'public.owners'::regclass;

-- 6. TRIGGERS SUR CLIENTS
SELECT
    '=== TRIGGERS CLIENTS ===' as section,
    '' as info;

SELECT
    tgname as trigger_name,
    proname as function_name,
    tgenabled as enabled
FROM pg_trigger t
JOIN pg_proc p ON t.tgfoid = p.oid
WHERE tgrelid = 'public.clients'::regclass
AND tgisinternal = false;

-- 7. TRIGGERS SUR OWNERS
SELECT
    '=== TRIGGERS OWNERS ===' as section,
    '' as info;

SELECT
    tgname as trigger_name,
    proname as function_name,
    tgenabled as enabled
FROM pg_trigger t
JOIN pg_proc p ON t.tgfoid = p.oid
WHERE tgrelid = 'public.owners'::regclass
AND tgisinternal = false;

-- 8. TRIGGERS SUR AUTH.USERS
SELECT
    '=== TRIGGERS AUTH.USERS ===' as section,
    '' as info;

SELECT
    tgname as trigger_name,
    proname as function_name,
    tgenabled as enabled
FROM pg_trigger t
JOIN pg_proc p ON t.tgfoid = p.oid
WHERE tgrelid = 'auth.users'::regclass
AND tgisinternal = false;

-- 9. POLITIQUES RLS SUR CLIENTS
SELECT
    '=== POLITIQUES RLS CLIENTS ===' as section,
    '' as info;

SELECT
    polname as policy_name,
    polcmd as command,
    CASE
        WHEN polpermissive THEN 'PERMISSIVE'
        ELSE 'RESTRICTIVE'
    END as type,
    pg_get_expr(polqual, polrelid) as using_expression,
    pg_get_expr(polwithcheck, polrelid) as with_check_expression
FROM pg_policy
WHERE polrelid = 'public.clients'::regclass;

-- 10. POLITIQUES RLS SUR OWNERS
SELECT
    '=== POLITIQUES RLS OWNERS ===' as section,
    '' as info;

SELECT
    polname as policy_name,
    polcmd as command,
    CASE
        WHEN polpermissive THEN 'PERMISSIVE'
        ELSE 'RESTRICTIVE'
    END as type,
    pg_get_expr(polqual, polrelid) as using_expression,
    pg_get_expr(polwithcheck, polrelid) as with_check_expression
FROM pg_policy
WHERE polrelid = 'public.owners'::regclass;

-- 11. VÉRIFIER SI RLS EST ACTIVÉ
SELECT
    '=== STATUT RLS ===' as section,
    '' as info;

SELECT
    schemaname,
    tablename,
    rowsecurity as rls_enabled
FROM pg_tables
WHERE schemaname = 'public'
AND tablename IN ('clients', 'owners');

-- 12. VÉRIFIER S'IL EXISTE UNE TABLE PROFILES
SELECT
    '=== TABLE PROFILES ? ===' as section,
    '' as info;

SELECT
    CASE
        WHEN EXISTS (
            SELECT 1 FROM information_schema.tables
            WHERE table_schema = 'public'
            AND table_name = 'profiles'
        )
        THEN 'OUI - La table profiles existe'
        ELSE 'NON - Aucune table profiles trouvée'
    END as result;

-- 13. COMPTE DES DONNÉES
SELECT
    '=== NOMBRE D''ENREGISTREMENTS ===' as section,
    '' as info;

SELECT
    'clients' as table_name,
    COUNT(*) as count
FROM public.clients
UNION ALL
SELECT
    'owners' as table_name,
    COUNT(*) as count
FROM public.owners
UNION ALL
SELECT
    'auth.users' as table_name,
    COUNT(*) as count
FROM auth.users;

-- 14. RÉSUMÉ FINAL
SELECT
    '=== RÉSUMÉ ===' as section,
    '' as info;

SELECT
    'Tables publiques' as category,
    COUNT(*) as count
FROM pg_tables
WHERE schemaname = 'public'
UNION ALL
SELECT
    'Triggers actifs' as category,
    COUNT(*) as count
FROM pg_trigger
WHERE tgisinternal = false
AND tgenabled = 'O'
UNION ALL
SELECT
    'Politiques RLS' as category,
    COUNT(*) as count
FROM pg_policy
WHERE polrelid IN ('public.clients'::regclass, 'public.owners'::regclass);
