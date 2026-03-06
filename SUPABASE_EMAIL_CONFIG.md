# Configuration Supabase pour l'accès immédiat avec période de grâce de 24h

## Configuration Auth requise dans Supabase Dashboard

Pour permettre aux utilisateurs de se connecter immédiatement sans confirmation email, vous devez modifier la configuration Supabase :

### 1. Désactiver la confirmation email obligatoire

1. Allez dans votre projet Supabase Dashboard
2. Naviguez vers **Authentication** > **Settings**
3. Trouvez la section **Email Auth**
4. **DÉSACTIVEZ** l'option "Enable email confirmations"

### 2. Configurer le délai d'expiration OTP (optionnel mais recommandé)

1. Dans la même section **Email Auth**
2. Cherchez "Email OTP Expiry"
3. Définissez à **86400 secondes** (24 heures) pour correspondre à la période de grâce

### 3. Template d'email de vérification (optionnel)

Personnalisez le template d'email dans **Authentication** > **Email Templates** > **Confirm signup**

Exemple de message :

```
Bonjour,

Merci de vous être inscrit sur notre plateforme !

Veuillez confirmer votre adresse email en cliquant sur le lien ci-dessous :

{{ .ConfirmationURL }}

Vous disposez de 24 heures pour confirmer votre email. Après ce délai, l'accès à votre compte sera bloqué jusqu'à confirmation.

Si vous n'avez pas créé de compte, vous pouvez ignorer cet email.

Cordialement,
L'équipe
```

## Comment ça fonctionne

### Inscription
1. L'utilisateur s'inscrit avec email/mot de passe
2. Un email de confirmation est envoyé automatiquement
3. L'utilisateur est connecté IMMÉDIATEMENT et redirigé vers son dashboard
4. Les données du formulaire (téléphone, nom entreprise) sont insérées dans la table `owners` ou `clients`

### Connexion
1. L'utilisateur peut se connecter même sans email confirmé
2. Si l'email n'est pas confirmé :
   - Vérification de la date de création du compte
   - Si < 24h : connexion autorisée avec message d'info
   - Si ≥ 24h : connexion refusée avec message explicite
3. Un toast s'affiche pour indiquer le statut

### Pendant l'utilisation
1. Un bandeau orange s'affiche en haut des dashboards si email non confirmé
2. Affiche le temps restant avant blocage
3. Permet de renvoyer l'email de confirmation
4. Vérification automatique toutes les minutes
5. Déconnexion automatique si 24h dépassées

## Tests recommandés

1. Créer un compte → Vérifier accès immédiat au dashboard
2. Se déconnecter et se reconnecter → Vérifier que la connexion fonctionne
3. Vérifier que le bandeau orange s'affiche
4. Cliquer sur "Renvoyer l'email" → Vérifier réception
5. Confirmer l'email → Vérifier disparition du bandeau
