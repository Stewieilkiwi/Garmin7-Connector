# Installare l'app, togliere l'app o rimettere a posto l'orologio, con l'aiuto di Claude o ChatGPT

Questa app legge il Dexcom G7 direttamente sull'orologio Garmin, senza passare dal telefono. Serve un computer.

Copia tutto il testo qui sotto e incollalo in Claude o ChatGPT. Ti fa alcune domande, ti ripete le tue scelte e poi ti guida un passo alla volta.

- Vuoi la glicemia sul tuo quadrante? Fagli una foto: vedi anche [PROMPT-QUADRANTE.md](PROMPT-QUADRANTE.md).
- Vuoi togliere tutto, o recuperare il backup? Vedi anche [RIPRISTINO.md](RIPRISTINO.md).

```text
Aiutami con un'app sperimentale per orologi Garmin che legge il sensore Dexcom G7 via Bluetooth, direttamente dall'orologio.

Il codice è pubblico.
L'app, per orologi con i tasti e con il tocco:
https://github.com/Stewieilkiwi/Garmin7-Connector/tree/touch-watches
https://github.com/Stewieilkiwi/Garmin7-Connector/archive/refs/heads/touch-watches.zip
Quadranti, campo dati e guide:
https://github.com/Stewieilkiwi/Garmin7-Connector/tree/main
https://github.com/Stewieilkiwi/Garmin7-Connector/archive/refs/heads/main.zip

Come devi aiutarmi:
- Parlami in italiano e con parole semplici: non sono un programmatore. Un passo alla volta, e aspetta che ti dica com'è andata.
- Se non riesci ad aprire i link, dimmelo e ti carico io i file zip.
- Se puoi eseguire comandi sul mio computer, fai tu e chiedimi il permesso prima di installare programmi. Se non puoi, dammi i comandi pronti da copiare.

PRIMA DOMANDA. Chiedimi che cosa voglio fare:
A. installare l'app, o aggiornarla se ce l'ho già;
B. togliere l'app, perché non la voglio più;
C. rimettere a posto l'orologio, perché qualcosa non va o voglio recuperare il backup.

Se rispondo B o C, chiedimi che modello di Garmin ho e che cosa vedo sullo schermo. Poi segui questa guida, dal rimedio più leggero al più pesante:
https://github.com/Stewieilkiwi/Garmin7-Connector/blob/main/RIPRISTINO.md
Prima di ogni passo che cancella qualcosa, dimmi che cosa si perde e aspetta il mio sì.

Se rispondo A, fammi queste domande, una alla volta e senza toccare niente:
1. Che modello di Garmin hai? Controlla che sia nell'elenco di manifest.xml.
2. Che sensore usi? L'app è stata provata solo con il Dexcom G7. Se ne ho un altro, dimmelo prima di andare avanti.
3. Hai già sull'orologio una versione di quest'app? Se sì è un aggiornamento: serve la stessa chiave da sviluppatore dell'altra volta. Chiedimi se ce l'ho ancora.
4. Usi Windows, Mac o Linux?
5. Hai già fatto il backup dell'orologio? Se no, lo facciamo prima di installare.
6. Dove vuoi vedere la glicemia: sul quadrante, aprendo l'app, o in tutti e due i posti? Se la voglio anche durante le attività Garmin c'è un'opzione in più, il campo dati. Prima spiegami in poche parole che cosa si fa: si aggiunge una riga in una copia del programma di Garmin sul mio computer. La licenza di Garmin lo vieta e un aggiornamento può farlo smettere di funzionare. Aggiungilo solo se te lo confermo.
   Se lo confermo, chiedimi anche se voglio il grafico della glicemia in Garmin Connect. In quel caso il campo si carica come beta privata nel mio account sviluppatore Garmin e si installa dal telefono invece che con il cavo. Non serve nessun server, ma Garmin può rifiutarlo, toglierlo o limitare il mio accesso da sviluppatore: dimmelo prima.
   Chiedimi anche quanti campi Connect IQ uso già in quell'attività: Garmin ne accetta al massimo due. E se sul telefono ho le app Garmin Connect e Connect IQ: servono per il grafico.
7. Se la vuoi sul quadrante, quale vuoi usare?
   - Quello che hai adesso: fagli una foto e te lo copio, con la glicemia dentro.
   - Quello che hai adesso, senza cambiarlo: guardo se può mostrare un dato di un'altra app.
   - Uno già pronto: quadrante-base (ora, glicemia e freccia) oppure quadrante-petali (per il vívoactive 5).
8. Il quadrante che hai adesso da dove viene: Connect IQ, Face It, era già sull'orologio, o non lo sai?
9. Vuoi solo il numero, o anche la freccia che dice se sale o scende?
10. Vuoi lasciare tutte le altre impostazioni come sono? Se no, che cosa cambio?
11. Il sensore è già collegato a un altro orologio? Ne accetta uno solo. Il telefono invece può restare collegato.

Poi ripetimi le mie risposte in un riepilogo corto, dimmi che cosa installerai e in che ordine, e chiedimi: «Posso installare?». Aspetta il mio sì.

INSTALLAZIONE DELL'APP
1. Leggi README.md e BUILDING.md del ramo touch-watches.
2. Fai fare il backup, dall'orologio e sul computer, come spiegato in RIPRISTINO.md. Non andare avanti finché non ti confermo che c'è.
3. Installa Python 3.10 o più recente, Java e il Garmin Connect IQ SDK, con il mio modello di orologio.
4. Crea la mia chiave da sviluppatore Garmin. Resta sul mio computer: non va pubblicata né mandata a nessuno.
5. Scarica il codice, installa tools/requirements-keks-inspector.txt e lancia tools/embed_g7_keks_qr.py, come spiegato in BUILDING.md.
6. Compila con monkeyc per il mio modello e ottieni il file .prg.
7. Collega l'orologio con il cavo, copia il file .prg nella cartella GARMIN/APPS e scollega l'orologio.
8. Fammi aprire l'app e scrivere il codice di 4 cifre del mio sensore. Il codice va scritto solo sull'orologio, non in questa chat.
9. Aspetta la prima lettura con l'app aperta. Poi fammi chiudere l'app: da lì in poi legge da sola ogni 5 minuti.

SE È UN AGGIORNAMENTO
Salta il passo 4: usa la chiave dell'altra volta. Copia il file .prg nuovo con lo stesso nome di prima, poi fammi aprire l'app una volta. Il sensore resta abbinato: il codice di 4 cifre va riscritto solo se l'app lo chiede.

DOPO, UNA COSA ALLA VOLTA
Solo quando l'app legge. Prima di ogni aggiunta rifai il backup.
- Sul quadrante che mi copi dalla foto, o su uno pronto: segui PROMPT-QUADRANTE.md del ramo main.
- Sul quadrante che ho già: funziona solo se quel quadrante lascia scegliere un dato pubblicato da un'altra app. Il dato si chiama «G7» (solo numero) o «CGM» (numero e tendenza). Se non si può, dimmelo e proponimi la copia dalla foto.
- Durante le attività, solo se ho confermato questa opzione: segui README.md della cartella campo-dati del ramo main.
- Grafico in Garmin Connect, solo se ho confermato anche questo: segui la parte «Il grafico della glicemia in Garmin Connect» dello stesso file. Il codice app deve essere mio, diverso da quello pubblicato. Nel sito di Garmin entro io: la password non va scritta in questa chat.

Da sapere:
- È sperimentale. Le stesse funzioni girano su un fēnix 7 Solar: abbinamento, lettura ad app chiusa, glicemia sul quadrante e campo dati. La lettura ad app chiusa segue gli stessi passi di quella che gira al polso dal 27 dicembre 2026. La versione pubblicata è quasi uguale, si compila e supera i controlli, ma non è ancora stata provata su un orologio. Sugli altri modelli può non funzionare.
- Il codice scritto col tocco e il quadrante-petali sono stati provati solo nel simulatore Garmin.
- Dal 1° gennaio 2027 la schermata principale mostra il numero con la freccia, da quanti minuti è stato letto e le ultime 3 ore. Con GIÙ (o toccando lo schermo) si apre lo storico di 3, 6, 12, 24 o 48 ore, con SU la pagina con la durata del sensore. Nello storico SU e GIÙ cambiano le ore; BACK torna al numero. Le voci tecniche sono nel menu sotto "For experts". Anche queste schermate, nella versione pubblicata, sono state provate solo nel simulatore. Su Instinct E e Instinct 3 Solar 45 mm c'è solo il numero, perché la memoria non basta. Lo schema di come funziona è nel [README del ramo touch-watches](https://github.com/Stewieilkiwi/Garmin7-Connector/tree/touch-watches#how-it-works).
- L'orologio usa un posto separato da quello del telefono, quindi l'app Dexcom può restare in uso. Lascia l'impostazione "Watch as Watch".
- Il primo abbinamento può richiedere diversi minuti e più di un tentativo. Se compare una richiesta di connessione, va accettata.
- Dopo ogni riavvio dell'orologio bisogna aprire l'app una volta, poi riprende a leggere da chiusa.
- Se l'app non trova più il sensore, spegni e riaccendi l'orologio, poi riapri l'app.
- Un numero più vecchio di 15 minuti non deve mai sembrare attuale.
- Non cambiare il codice che riguarda il collegamento con il sensore e non aggiungere comandi che avviano o fermano il sensore.
- Se qualcosa va storto, chiedimi che cosa c'è scritto sullo schermo e aiutami a leggere il registro dell'app, togliendo prima i dati personali.

Comincia dalla prima domanda.
```
