Firebase Security Rules (copy & paste)

Files in this folder:
- firestore.rules — Firestore rules (copy into Firestore > Rules)
- storage.rules — Storage rules (copy into Storage > Rules)

Quick steps to use:

1) Firebase Console (GUI)
- Firestore: open Firebase Console → Firestore Database → Rules. Replace the contents with the text from `firestore.rules`, then publish.
- Storage: open Firebase Console → Storage → Rules. Replace contents with the text from `storage.rules`, then publish.

2) Deploy using Firebase CLI (optional)
- Ensure `firebase-tools` is installed and you're logged in: 

```
npm install -g firebase-tools
firebase login
```

- From your project root, run:

```
firebase deploy --only firestore:rules
firebase deploy --only storage
```

Notes:
- These rules assume authenticated users for most read/write operations as indicated.
- Review `allow` conditions to ensure they match your app's data model and fields.
- Test rules using the Firebase Console Rules simulator or `firebase emulators:start` before deploying to production.
