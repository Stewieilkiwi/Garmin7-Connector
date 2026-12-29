# Tornare indietro: backup, togliere l'app, ripristinare l'orologio

- [Prima di installare: il backup](#prima-di-installare-il-backup)
- [Non vuoi più l'app: come togliere tutto](#non-vuoi-più-lapp-come-togliere-tutto)
- [Qualcosa non va: dal rimedio più leggero al più pesante](#se-qualcosa-non-va-dal-rimedio-più-leggero-al-più-pesante)
- [Rimettere il backup](#4-rimettere-il-backup)

Queste app non modificano il sensore: l'app Dexcom sul telefono continua a funzionare. Se devi ripristinare l'orologio, **non serve fermare o cambiare il sensore**.

## Prima di installare: il backup

1. **Sincronizza** l'orologio con Garmin Connect.
2. **Fai il backup dall'orologio.** Sul fēnix 7: tieni premuto MENU > Sistema > Backup e ripristino > Esegui backup ora. Il backup finisce nel tuo account Garmin Connect. Accendi anche i backup automatici. Nel manuale del vívoactive 5 questa voce non l'abbiamo trovata: guarda se c'è sul tuo.
3. **Fai anche una copia sul computer.** Collega l'orologio col cavo e copia la cartella `GARMIN` in una cartella con la data. Le mappe e la musica si possono saltare. Controlla che dentro `GARMIN/Backup/Backups` ci sia `settings_backup.bak`, e guarda la data: è il giorno a cui potrai tornare.
4. **Una novità alla volta.** Installa una sola app o un solo quadrante, usalo per un po', poi passa al successivo. Così sai chi ha creato il problema.

La copia contiene dati personali: tienila per te, non pubblicarla e non mandarla a nessuno.

## Non vuoi più l'app: come togliere tutto

1. **Cambia quadrante.** Se usi un quadrante con la glicemia, scegline prima un altro. Quello che avevi prima è ancora nell'elenco.
2. **Togli il campo dati** «G7 Glicemia», se l'hai aggiunto alle schermate delle attività, e metti al suo posto un altro dato. Se l'avevi installato dal telefono, toglilo dall'app Connect IQ. La tua beta privata si cancella dall'area sviluppatori di Garmin.
3. **Collega l'orologio al computer e apri Garmin Express.** Scegli l'orologio e apri l'elenco delle app Connect IQ installate. Togli il quadrante con la glicemia, il campo «G7 Glicemia» se c'è, e poi l'app «Garmin7 Connector». Su un fēnix 7 ha funzionato anche con i programmi copiati col cavo. Nella cartella `GARMIN/APPS` invece possono non vedersi più, anche se sono installati.
4. **Se nell'elenco non ci sono**, prova dall'app **Connect IQ Store** sull'orologio, tra le app installate. Su alcuni modelli c'è chi segnala che dal telefono i programmi copiati col cavo [non si riescono a togliere](https://forums.garmin.com/apps-software/mobile-apps-web/f/connect-iq-store-android/367795/bug-regression-can-t-delete-side-loaded-apps-from-connect-iq/1763853).
5. **Riavvia l'orologio** e controlla che non ci siano più.

Che cosa succede dopo:
- Il sensore continua a funzionare con il telefono. Non va fermato né cambiato.
- Le attività già registrate restano.
- Non serve rimettere il backup. Fallo solo se vuoi anche le vecchie impostazioni: [ecco come](#4-rimettere-il-backup).
- Il ripristino completo toglie tutto, ma è l'ultima possibilità: cancella anche il resto.

## Se qualcosa non va: dal rimedio più leggero al più pesante

### 1. L'app non legge più il sensore
Riavvia l'orologio: spesso basta questo.
- **fēnix 7:** tieni premuto LIGHT finché si spegne, poi premilo di nuovo per accenderlo.
- **vívoactive 5:** tieni premuto per 15 secondi il pulsante indicato nel manuale, finché si spegne. Poi tienilo premuto un secondo per accenderlo.

Dopo **ogni** riavvio apri l'app e lasciala aperta fino alla prima lettura. Poi puoi chiuderla: riprende a leggere da sola.

### 2. L'orologio funziona, ma l'app o il quadrante danno fastidio
Toglili, come spiegato in [Non vuoi più l'app](#non-vuoi-più-lapp-come-togliere-tutto).

### 3. L'orologio si riavvia di continuo
1. Prova a spegnerlo tenendo premuto il pulsante di accensione, poi collegalo al computer.
2. Se il computer lo vede, togli l'ultima app installata e riavvia.
3. Se non lo vede o non basta, resta il **ripristino completo**, che **cancella tutto**: impostazioni, attività non sincronizzate, app e collegamento al telefono.
   - Se riesci ad aprire il menu, sul fēnix 7: MENU > Sistema > Ripristina > Elimina dati e ripristina impostazioni.
   - Se il menu non si apre, sul forum Garmin è descritta questa procedura per il fēnix 7. A orologio spento tieni premuti START e BACK, poi premi LIGHT per accenderlo. Lascia START al primo bip e BACK al secondo. Usala solo come ultima possibilità. Se non funziona, contatta l'assistenza Garmin.

### 4. Rimettere il backup

**Dal telefono (metodo del manuale Garmin, fēnix 7)**
1. Collega di nuovo l'orologio a Garmin Connect.
2. Nell'app: menu > Dispositivi Garmin > il tuo orologio > Sistema > Backup e ripristino > Backup dei dispositivi.
3. Scegli la data, poi Ripristina, e aspetta la sincronizzazione.
4. Sull'orologio premi START e conferma. L'orologio si riavvia con le tue impostazioni.

**Dal computer, senza telefono** (non è nel manuale; ha funzionato una volta, su un fēnix 7 con software 28.08)
1. Usa solo la copia fatta **dallo stesso orologio** e con la stessa versione del software.
2. Dalla tua copia, cartella `GARMIN/Backup/Backups`, prendi `settings_backup.bak` e, se c'è, `content_backup_0.bak`.
3. Copiali sull'orologio nella cartella `GARMIN/Backup/Restore`.
4. Stacca il cavo. Sull'orologio apri Sistema > Backup e ripristino e conferma il ripristino.

Sugli altri modelli, vívoactive 5 compreso, il metodo dal computer non è stato provato.

### 5. Dopo il ripristino
- Collega di nuovo l'orologio al telefono, se serve.
- Le app copiate col cavo non tornano col backup: vanno installate di nuovo.
- G7 Scout ha perso l'abbinamento: aprila, scrivi il codice di 4 cifre del sensore e aspetta. Possono volerci diversi minuti.
- Se l'orologio si riavviava, **non rimettere la stessa versione** che ha creato il problema.

## Il testo da dare a Claude o ChatGPT

```text
Ho installato sul mio orologio Garmin un'app con il cavo. Voglio toglierla, oppure rimettere a posto l'orologio.
Leggi questa guida e seguila nell'ordine, dal rimedio più leggero al più pesante:
https://github.com/Stewieilkiwi/Garmin7-Connector/blob/main/RIPRISTINO.md
Parlami in italiano, con parole semplici, un passo alla volta. All'inizio chiedimi se voglio solo togliere l'app o se l'orologio ha un problema, che modello ho, che cosa vedo sullo schermo e se ho un backup.
Prima di qualunque passo che cancella dei dati, dimmelo chiaramente e aspetta il mio sì.
```

## Da dove vengono queste informazioni
- Manuale Garmin fēnix 7: [backup e ripristino](https://www8.garmin.com/manuals/webhelp/GUID-C001C335-A8EC-4A41-AB0E-BAC434259F92/EN-US/GUID-EE48B393-454D-4F32-B8B0-F598F2E8CB0A.html), [ripristino da Garmin Connect](https://www8.garmin.com/manuals/webhelp/GUID-C001C335-A8EC-4A41-AB0E-BAC434259F92/EN-US/GUID-84E6578A-579D-464C-BF8A-8FB3BFC458B9.html), [ripristino delle impostazioni](https://www8.garmin.com/manuals/webhelp/GUID-C001C335-A8EC-4A41-AB0E-BAC434259F92/EN-US/GUID-46551446-AAE7-451C-B857-7D86AD7747EE.html)
- Manuale Garmin vívoactive 5: [riavvio](https://www8.garmin.com/manuals-apac/webhelp/vivoactive5/EN-SG/GUID-AD98BC56-8263-4903-B0C2-ECBB9EE040B2-6788.html), [ripristino delle impostazioni](https://www8.garmin.com/manuals-apac/webhelp/vivoactive5/EN-SG/GUID-0D66791C-A514-4463-94A1-7539FCCFFD16-8969.html)
- Forum Garmin: [ripristino con i tasti sul fēnix 7](https://forums.garmin.com/outdoor-recreation/outdoor-recreation/f/fenix-7-series/397955/stuck-in-reset-to-default-loop-after-the-latest-update-13-december-2024-with-software-19-34)
- Il resto è l'esperienza fatta su un solo fēnix 7.

I nomi dei menu possono cambiare un po' secondo il modello e la versione.
