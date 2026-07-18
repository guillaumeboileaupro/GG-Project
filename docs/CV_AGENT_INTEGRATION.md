# Intégration privée de l’agent CV en TypeScript

## Architecture retenue

L’agent CV est intégré directement à GG-Project. Il n’utilise ni Python, ni Streamlit, ni conteneur séparé.

- le frontend est une page Angular sous `/admin/cv-agent` ;
- la logique métier est un module NestJS sous `/cv-agent` ;
- les candidatures privées sont stockées dans MongoDB dans la collection `cv_applications` ;
- le profil général existant reste la source de vérité ;
- `/cv` et `/public/cv` restent le CV public général.

Un CV ciblé ne modifie jamais automatiquement le profil public.

## API privée

Le module `CvAgentModule` expose uniquement des routes authentifiées et réservées aux administrateurs :

```text
GET    /cv-agent
GET    /cv-agent/:id
POST   /cv-agent/generate
PATCH  /cv-agent/:id
DELETE /cv-agent/:id
```

Chaque requête est protégée par `JwtAuthGuard` et `AdminOnlyGuard`.

Les documents sont toujours filtrés par `userId`. Un administrateur ne peut donc lire ou modifier que ses propres candidatures dans ce module.

## Génération

La génération est entièrement écrite en TypeScript.

Sans fournisseur externe configuré, le module utilise un moteur local déterministe :

- extraction des mots-clés de l’offre ;
- classement des expériences existantes selon leur pertinence ;
- sélection des compétences réellement présentes dans le profil ;
- identification des écarts qui ne doivent pas être inventés ;
- génération d’un résumé ciblé et d’une lettre de base.

Le moteur local ne crée aucune expérience, compétence, date, entreprise ou résultat absent du profil source.

Un fournisseur compatible avec l’API de chat OpenAI peut être activé avec :

```env
CV_AGENT_API_URL=
CV_AGENT_API_KEY=
CV_AGENT_MODEL=
```

Les trois variables doivent être présentes. En cas d’absence, d’erreur réseau, de réponse invalide ou de délai dépassé, la génération locale TypeScript est utilisée.

Aucune clé réelle ne doit être commitée.

## Frontend Angular

La page `/admin/cv-agent` permet de :

- saisir l’entreprise, le poste, le lien et le texte d’une offre ;
- générer une candidature ciblée ;
- consulter l’analyse, les compétences retenues et les expériences sélectionnées ;
- consulter la lettre proposée ;
- suivre l’état de la candidature ;
- ajouter des notes privées ;
- exporter une candidature en JSON ;
- supprimer une candidature.

La page ne contient aucun lien vers une interface externe et ne dépend d’aucun sous-domaine supplémentaire.

## Déploiement

Aucun nouveau service Docker n’est nécessaire. Le module est livré avec l’API NestJS existante et la page avec le frontend Angular existant.

Il ne faut pas ajouter :

- d’image Python ;
- de service Streamlit ;
- de montage vers un dépôt `CV` ;
- de port `8501` ;
- de route Traefik `cv-agent.<DOMAIN_BASE>` ;
- de script `scripts/cv-agent/manage.sh`.

La stack habituelle de GG-Project suffit.

## Vérifications

```bash
cd personal-cloud-api
npm ci
npm run build
npm run lint
npm test -- --runInBand

cd ../personal-cloud-front
npm ci
npm run build
npm run lint
npm run test -- --watch=false --browsers=ChromeHeadless
```

Vérifier ensuite manuellement :

1. qu’un non-administrateur ne peut pas ouvrir `/admin/cv-agent` ;
2. qu’un administrateur peut générer une candidature ;
3. que la candidature persiste après redémarrage ;
4. que `/cv` reste strictement inchangé ;
5. qu’aucune clé n’apparaît dans les logs ou les réponses API.
