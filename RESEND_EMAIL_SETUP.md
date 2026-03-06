# Configuration des Notifications Email avec Resend

Ce guide explique comment configurer les notifications email automatiques pour votre plateforme de location de bateaux en utilisant Resend.

## Vue d'ensemble

Votre plateforme est configurée pour envoyer automatiquement des emails via Resend pour :
- **Nouveaux messages** : Notification quand un utilisateur hors-ligne reçoit un message
- **Confirmations de réservation** : Email de confirmation après paiement réussi
- **Rappels de réservation** : Rappels 24h avant la location

## Configuration Requise

### 1. Créer un compte Resend

1. Allez sur [resend.com](https://resend.com)
2. Créez un compte (gratuit jusqu'à 3000 emails/mois)
3. Vérifiez votre email

### 2. Configurer votre domaine

Pour utiliser `noreply@locationbateau.xyz` :

1. Dans le dashboard Resend, allez dans **Domains**
2. Cliquez sur **Add Domain**
3. Entrez `locationbateau.xyz`
4. Resend vous donnera des enregistrements DNS à configurer :
   - **MX records** (pour recevoir les emails)
   - **TXT records** (pour SPF, DKIM)
   - **CNAME records** (pour DKIM)

5. Allez dans votre hébergeur DNS (OVH, Cloudflare, etc.)
6. Ajoutez tous les enregistrements fournis par Resend
7. Attendez la vérification (généralement 5-10 minutes)

### 3. Obtenir votre clé API

1. Dans Resend, allez dans **API Keys**
2. Cliquez sur **Create API Key**
3. Nommez la clé : `Production - Location Bateau`
4. Sélectionnez **Sending access**
5. Copiez la clé API (commence par `re_...`)

### 4. Configurer Supabase

1. Allez dans votre projet Supabase : [supabase.com/dashboard](https://supabase.com/dashboard)
2. Sélectionnez votre projet
3. Dans le menu, cliquez sur **Project Settings** → **Edge Functions**
4. Sous **Function Secrets**, ajoutez :
   - **Nom** : `RESEND_API_KEY`
   - **Valeur** : Votre clé API Resend (ex: `re_xxxxxxxxxxxxx`)
5. Cliquez sur **Save**

## Emails Configurés

### 1. Notification de Message (send-message-email-notification)

**Déclencheur** : Un utilisateur reçoit un message alors qu'il est hors-ligne (pas d'activité depuis 5+ minutes)

**Contenu** :
- Nom de l'expéditeur
- Aperçu du message (150 premiers caractères)
- Nom du bateau concerné
- Lien pour répondre

**Adresse d'envoi** : `Location Bateau <noreply@locationbateau.xyz>`

### 2. Confirmation de Réservation (send-booking-confirmation-email)

**Déclencheur** : Paiement Stripe réussi

**Contenu** :
- Détails de la réservation (dates, bateau, prix)
- Informations du propriétaire
- Instructions pour le check-in
- Rappel de la caution

### 3. Rappels de Réservation (check-booking-reminders)

**Déclencheur** : Exécuté automatiquement toutes les heures (via Supabase Cron)

**Contenu** :
- Rappel 24h avant la location
- Détails de la réservation
- Coordonnées du propriétaire

## Test de Configuration

### Vérifier que Resend est connecté

1. Dans Supabase, allez dans **Edge Functions**
2. Sélectionnez `send-message-email-notification`
3. Cliquez sur **Invoke**
4. Utilisez ce payload de test :

```json
{
  "recipientId": "00000000-0000-0000-0000-000000000000",
  "recipientEmail": "votre-email@exemple.com",
  "recipientName": "Test Utilisateur",
  "senderName": "Système Test",
  "messagePreview": "Ceci est un test de notification email",
  "boatName": "Bateau Test",
  "conversationId": "00000000-0000-0000-0000-000000000000"
}
```

5. Vérifiez votre boîte de réception

### Vérifier les logs

Dans Supabase Edge Functions, vous pouvez voir les logs :
- Succès d'envoi d'email
- Erreurs de configuration
- Vérifications de statut en ligne

## Troubleshooting

### "RESEND_API_KEY not configured"

**Solution** : La clé API n'est pas définie dans Supabase
1. Vérifiez que vous avez bien ajouté `RESEND_API_KEY` dans Project Settings → Edge Functions → Secrets
2. Redéployez la fonction après avoir ajouté la clé

### "Domain not verified"

**Solution** : Votre domaine n'est pas vérifié dans Resend
1. Vérifiez les enregistrements DNS dans votre hébergeur
2. Attendez la propagation DNS (jusqu'à 24h)
3. Utilisez [whatsmydns.net](https://whatsmydns.net) pour vérifier la propagation

### Les emails arrivent en spam

**Solution** : Configuration SPF/DKIM incomplète
1. Vérifiez que TOUS les enregistrements DNS de Resend sont configurés
2. Ajoutez un enregistrement DMARC :
   ```
   Type: TXT
   Nom: _dmarc.locationbateau.xyz
   Valeur: v=DMARC1; p=none; rua=mailto:dmarc@locationbateau.xyz
   ```

### Les emails ne sont pas envoyés

**Solution** : Vérifiez les logs Supabase
1. Allez dans **Edge Functions** → **Logs**
2. Recherchez les erreurs
3. Vérifiez que le destinataire n'est pas en ligne (l'email n'est envoyé que si hors-ligne)

## Monitoring

### Statistiques d'envoi

Dans Resend Dashboard :
- **Emails** : Voir tous les emails envoyés
- **Analytics** : Taux de délivrabilité, ouvertures, clics
- **Logs** : Détails de chaque envoi

### Quotas

Plan Gratuit Resend :
- 3,000 emails/mois
- 100 emails/jour
- Tous les domaines vérifiés

Pour plus d'emails :
- **Pro** : 50,000 emails/mois ($20/mois)
- **Business** : Volume personnalisé

## Personnalisation

### Modifier l'expéditeur

Dans chaque Edge Function, ligne `from:` :

```typescript
from: "Votre Nom <noreply@votredomaine.com>"
```

### Modifier le template d'email

Les templates HTML sont dans chaque Edge Function :
- `send-message-email-notification/index.ts` ligne 82+
- `send-booking-confirmation-email/index.ts` ligne 50+

### Ajouter des variables d'environnement

Dans Supabase Project Settings → Edge Functions → Secrets :
- `SITE_URL` : URL de votre site (ex: `https://locationbateau.xyz`)
- `SUPPORT_EMAIL` : Email de support (ex: `support@locationbateau.xyz`)

## Support

- **Documentation Resend** : [resend.com/docs](https://resend.com/docs)
- **Supabase Edge Functions** : [supabase.com/docs/guides/functions](https://supabase.com/docs/guides/functions)
- **Support Resend** : [resend.com/support](https://resend.com/support)

---

**Note importante** : Les emails sont envoyés uniquement aux utilisateurs hors-ligne pour ne pas spammer les utilisateurs actifs sur la plateforme.
