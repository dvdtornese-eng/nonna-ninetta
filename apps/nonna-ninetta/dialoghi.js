/* =========================================================
   NONNA NINETTA — dialoghi editoriali (dossier 6.3)
   Qui stanno le frasi di carattere della nonna: saluti, giro della masseria, incoraggiamenti.
   Regola: nessuna frase afferma fatti su ricette, storia o luoghi. I fatti arrivano solo dal
   ricettario (database) e la nonna li costruisce da lì (vedi nonna.js, saluto della festa).
   Le parole in dialetto sono espressioni affettuose comuni; la redazione può correggerle qui.
   ========================================================= */
window.DIALOGHI={
 saluti:{
  mattina:["Buongiorno! Il caffè è sul fuoco, siediti un momento.","Bongiornu! Oggi la giornata è lunga, cominciamo con calma.","Ben svegliato. Io sono in piedi da un pezzo, sai?"],
  pomeriggio:["Eccoti! Il pomeriggio è il momento giusto per impastare.","Buon pomeriggio. Vieni, che ti faccio vedere una cosa.","Ah, sei arrivato! Stavo giusto pensando a cosa cucinare."],
  sera:["Buonasera! Si cena tardi qui, abbiamo tempo.","Bonasira. Il fuoco è acceso, mettiti comodo.","Eccoti, a quest'ora la masseria è più bella."],
  notte:["È tardi, ma per una ricetta c'è sempre tempo.","A quest'ora dormono pure le galline. Tu che fai sveglio?","Notte fonda. Parliamo piano, che il gatto dorme."]
 },
 stagioni:{
  primavera:"In primavera l'orto si risveglia.",
  estate:"Con questo caldo si cucina presto la mattina.",
  autunno:"L'autunno porta la voglia di cose calde.",
  inverno:"D'inverno il focolare non si spegne mai."
 },
 tempo:{
  pioggia:"Senti che pioggia? Oggi si sta dentro a cucinare.",
  nuvoloso:"Il cielo è coperto, ma in cucina fa caldo lo stesso."
 },
 // il giro della masseria (attività quotidiana): frasi brevi, non sempre
 giro:{
  tavola:["Qui stendo la pasta da quando ero bambina.","Un po' di farina sulla tavola, e si comincia."],
  focolare:["Il focolare è il cuore della masseria.","Do un'occhiata alla pignata."],
  forno:["Il forno a legna vuole pazienza.","Controllo se il forno è caldo."],
  tagliere:["Intanto affetto una zucchina.","Il coltello buono sta sempre vicino al tagliere."],
  orto:["Vado a vedere l'orto.","Nell'orto c'è sempre qualcosa da fare."],
  pozzo:["Un secchio d'acqua fresca dal pozzo.","L'acqua del pozzo è fresca anche d'estate."],
  belvedere:["Da qui si vede il mare. Mi riposo un momento.","Guarda che vista. Due minuti e torno."],
  sala:["Apparecchio la tavola, che non si sa mai chi arriva.","Sistemo la tavola in sala, sotto la volta."],
  dispensa:["Vediamo cosa c'è nella credenza.","Il formaggio sta in credenza, al fresco."],
  cantina:["Scendo un attimo in cantina.","In cantina si sta freschi."],
  uliveto:["Vado a vedere gli ulivi.","Faccio due passi tra gli ulivi."]
 },
 // primo tocco: la nonna saluta
 tocco:["Ciao, beddhu meu!","Oh, eccoti qua!","Ue', ciao! Dimmi pure, sono qui.","Eh, che c'è? Mi hai fatto spaventare!","Ciao ciao! Hai visto quanto c'è da fare?","Mena, non stare con le mani in mano."],
 // secondo tocco: lascia quello che fa e va in un altro luogo
 vado:{
  pozzo:["Va bene, va bene: vado a tirare su l'acqua.","Hai ragione, l'acqua non viene da sola. Vado al pozzo."],
  orto:["E allora vado nell'orto. Vieni a vedere?","Mi hai convinta: due passi fino all'orto."],
  focolare:["Uh, il fuoco! Vado a dare un'occhiata alla pignata.","Va bene, torno al focolare."],
  tavola:["Allora torno a impastare.","Sciamu, alla tavola: la pasta non si fa da sola."],
  belvedere:["Sai che ti dico? Vado a guardare il mare.","Mi prendo un momento al belvedere."]
 },
 riposo:["Mi siedo un momento al belvedere. Chiamami quando vuoi.","Riposo gli occhi un minuto. Se mi tocchi, torno."],
 sveglia:["Eccomi, eccomi! Dove eravamo?","Uh, mi ero incantata a guardare il mare."],
 cucina:{
  inizio:"Allora, mani lavate e si comincia.",
  aiuto:["Piano, guarda come faccio io.","Ecco, così. Senza fretta.","Te lo rifaccio vedere."],
  timer:"Tempo! Vediamo come sta venendo.",
  fine:"Brava, brava! È venuta proprio bene."
 },
 // la nonna dice sempre se una cosa non è verificata (dossier 7.4)
 nonVerificato:"Questo non lo trovo nel mio ricettario, e non voglio inventare. Chiedi alla redazione di controllare.",
 senzaRete:"Senza la rete posso dirti solo quello che c'è nel ricettario."
};
