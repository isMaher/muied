---
title: Privacy policy
permalink: /privacy/
---

# Muied privacy policy

[العربية](ar/)

Effective date: 20 December 2026

Muied (مُعِدّ) is a free health app made by Issam Maher Rashwan. It has no ads, no account and no server of its own. This page explains what the app keeps, where it keeps it, and the one case where text leaves your phone. It is written with the Saudi Personal Data Protection Law (PDPL) in mind.

## The short version

- Your health records stay on your phone.
- We, the developer, never receive your data. There is no account, no analytics, no ads and no crash reporting.
- Doctor.AI is off until you set it up. When you use it, the questions you type go to the AI service you chose. Nothing else is sent.

## What the app stores

Everything below is saved only on your phone, inside the app's private storage:

- Your profile: name, birth date, sex, blood type, height, weight, allergies, chronic conditions, and an emergency contact's name and phone number. Every field is optional.
- Medical records: visit details you type (specialty, complaint, tests, diagnosis, medication) and any photos or files you attach.
- Medicines, doses you mark as taken, and appointments.
- Settings: language, theme, app lock on or off, and the Doctor.AI address and model.
- Your Doctor.AI key, if you add one, in the phone's secure key storage (Android Keystore).

Doctor.AI chats are kept in memory only. They are not saved, and they are gone when the app closes.

Reminders are scheduled by your phone's own notification system. They do not use the internet.

## What leaves your phone

Only two things, and only when you act:

1. **Doctor.AI messages.** When you turn on Doctor.AI and send a message, the app sends your typed message and the recent messages of the same chat to the AI service you set up. Your profile, records, attachments and reminders are never sent. The service also sees your internet (IP) address, as with any website.
2. **Files you share.** When you share a PDF summary, the phone's share menu sends it to the app or person you choose. Muied does not send it anywhere by itself.

If you never set up Doctor.AI and never share a file, nothing leaves your phone.

### Phone backup

Android's own backup is off for Muied. Its data is not copied to your Google account and is not moved to a new phone by device transfer. To move your data, use **Back up now** in the app. It makes a backup file locked with a passphrase you choose. Without the passphrase the file cannot be opened. You decide where to keep the file; Muied does not upload it anywhere.

## Third parties

Muied has no partners and does not sell or share data. The only outside services are the ones you choose for Doctor.AI:

- **OpenRouter** (United States), the default choice. You paste your own OpenRouter key. OpenRouter passes your message to the AI model you picked, run by a model provider that may be in another country. Some free models may keep prompts or use them for training. Check [OpenRouter's privacy policy](https://openrouter.ai/privacy) and your OpenRouter privacy settings before you use it.
- **Your own server** (for example Ollama). If you point Doctor.AI at a server you run, your messages go only to that server.

Using OpenRouter means your typed text is transferred outside Saudi Arabia. Do not type names, ID numbers, phone numbers or anything you would not want a third party to read.

## Children

Muied is for adults aged 18 and over. The app asks you to confirm your age when you first open it.

## Your rights

Under the PDPL you have the right to know about, get a copy of, correct and delete your personal data. Because your data stays on your phone, you control all of it directly:

- **See and correct:** open any record, profile field or reminder and edit it.
- **Delete:** delete any record, medicine or appointment in the app, or use **Delete all my data** to remove everything in one step, the encryption key included. Uninstalling the app also deletes all its data from the phone.
- **Copy:** share a PDF summary of a record, or make a backup file that you can restore yourself.
- **Doctor.AI:** remove your key or change the address in Doctor.AI settings to stop sending messages. For data held by OpenRouter or a model provider, contact them directly; we cannot reach it.

## Security

- The data sits in the app's private storage, which other apps cannot read.
- The app database (records, profile, medicines, appointments) and attachments are encrypted on the phone. The key is made on your phone and kept in the Android Keystore (the Keychain on iOS). It never leaves the phone and is not part of any backup.
- You can turn on an app lock that uses your phone's fingerprint, face or passcode.
- Your Doctor.AI key is kept in the phone's secure key storage.
- Doctor.AI requests to OpenRouter use an encrypted (HTTPS) connection. If you use your own server, the connection is only as secure as the address you enter; a plain `http://` address is not encrypted.
- Backup files you make in the app are encrypted with your passphrase.

Encryption protects the data if someone copies the phone's storage. It does not help if someone can unlock your phone, so keep a screen lock on it.

## Changes to this policy

We will post any change on this page with a new effective date. The full history is public in the [project repository](https://github.com/isMaher/muied/commits/main/docs/privacy).

## Contact

Issam Maher Rashwan. Open an issue at [github.com/isMaher/muied/issues](https://github.com/isMaher/muied/issues). Do not put health details in a public issue.
