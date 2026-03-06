# Configuration Supabase - Réinitialisation de Mot de Passe

## DIAGNOSTIC - Lien invalide ou expiré

Si vous voyez toujours le message **"Lien invalide ou expiré"**, suivez cette procédure :

### ÉTAPE 1 : Page de Debug

1. Allez sur votre Supabase Dashboard > Authentication > URL Configuration
2. Copiez votre **Site URL** actuel (exemple : `https://votre-app.netlify.app`)
3. Dans **Redirect URLs**, ajoutez TEMPORAIREMENT :
   ```
   https://votre-app.netlify.app/debug-reset-password
   ```
4. Allez sur `/forgot-password` et demandez un nouveau lien
5. Cliquez sur le lien dans l'email
6. **CHANGEZ MANUELLEMENT** l'URL dans le navigateur :
   - Remplacez `/reset-password` par `/debug-reset-password`
7. Prenez une capture d'écran de la page debug

La page debug vous dira EXACTEMENT ce qui ne va pas :
- ✓ Si le token est présent dans l'URL
- ✗ Si le token est manquant (problème de configuration Supabase)
- Test de session automatique

### ÉTAPE 2 : Configuration Supabase

Allez dans : **Settings > Authentication > URL Configuration**

#### Site URL (CRITIQUE)

```
https://votre-domaine.com
```

**EXEMPLES VALIDES :**
- ✓ `https://boatrental.netlify.app`
- ✓ `http://localhost:5173`
- ✓ `https://www.votre-site.com`

**EXEMPLES INVALIDES :**
- ✗ `https://boatrental.netlify.app/` (slash à la fin)
- ✗ `https://boatrental.netlify.app/reset-password` (avec path)
- ✗ `boatrental.netlify.app` (sans https://)

#### Redirect URLs

Ajoutez les URLs suivantes (une par ligne) :

```
http://localhost:5173/reset-password
http://localhost:5173/debug-reset-password
https://votre-domaine.com/reset-password
https://votre-domaine.com/debug-reset-password
```

⚠️ L'URL DOIT CORRESPONDRE EXACTEMENT à votre domaine (y compris `www.` si vous l'utilisez)

### ÉTAPE 3 : Email Template

Dans : **Settings > Authentication > Email Templates > Reset Password**

Le template par défaut devrait être :

```html
<h2>Réinitialisation de mot de passe</h2>

<p>Suivez ce lien pour réinitialiser votre mot de passe :</p>

<p><a href="{{ .SiteURL }}/reset-password#access_token={{ .Token }}&type=recovery&refresh_token={{ .RefreshToken }}">Réinitialiser mon mot de passe</a></p>

<p>Ou copiez et collez cette URL dans votre navigateur :</p>

<p>{{ .SiteURL }}/reset-password#access_token={{ .Token }}&type=recovery&refresh_token={{ .RefreshToken }}</p>
```

⚠️ **NE MODIFIEZ PAS** les variables entre `{{ }}` - elles sont injectées par Supabase

### ÉTAPE 4 : Test complet

1. **Sauvegardez** toutes les modifications dans Supabase Dashboard
2. **Attendez 1-2 minutes** (propagation des changements)
3. Allez sur `/forgot-password`
4. Demandez un **NOUVEAU** lien (les anciens liens NE FONCTIONNERONT PAS)
5. Vérifiez votre email
6. Cliquez sur le lien

### Problèmes spécifiques et solutions

#### "Invalid recovery link or token missing" dans la console

**Cause** : Le token n'arrive pas dans l'URL

**Solution** :
1. Vérifiez que **Site URL** dans Supabase = votre domaine exact
2. Vérifiez que l'URL est dans **Redirect URLs**
3. Demandez un NOUVEAU lien (après avoir corrigé la config)

#### La page affiche "Lien invalide" sans logs dans la console

**Cause** : Le hash est capturé mais la session n'est pas établie

**Solution** :
1. Utilisez `/debug-reset-password` pour voir l'état exact
2. Vérifiez le "Session Test Result" dans la page debug
3. Si vous voyez "SUCCESS", le problème vient d'ailleurs

#### Le lien redirige vers `/reset-password` mais sans hash

**Cause** : Supabase redirige vers une URL différente que celle configurée

**Solution** :
1. Regardez l'URL dans l'email (clic droit > copier l'adresse du lien)
2. Comparez avec votre **Site URL** dans Supabase
3. Ils doivent être IDENTIQUES (incluant http vs https, www vs non-www)

### Architecture technique (pour développeurs)

#### Flux normal

1. User clique sur le lien email : `https://app.com/reset-password#access_token=xxx&type=recovery&refresh_token=yyy`
2. `ResetPasswordPage` se monte et capture IMMÉDIATEMENT le hash
3. Appelle `supabase.auth.setSession()` avec les tokens
4. `AuthContext` reçoit l'événement `PASSWORD_RECOVERY` et maintient la session
5. Formulaire de changement de mot de passe s'affiche
6. User change son mot de passe via `supabase.auth.updateUser()`

#### Corrections appliquées

1. **Capture immédiate** : `useEffect` capture le hash AVANT toute autre action
2. **setSession explicite** : Utilise `setSession()` au lieu de `getUser()`
3. **PASSWORD_RECOVERY event** : AuthContext ne charge pas les profils pendant la récupération
4. **Nettoyage URL** : Le hash est supprimé après capture

### Support

Si après TOUS ces tests le problème persiste :

1. Allez sur `/debug-reset-password` après avoir cliqué sur le lien
2. Prenez une capture d'écran complète
3. Vérifiez la section "Diagnostic" de la page debug
4. Partagez les résultats pour analyse
