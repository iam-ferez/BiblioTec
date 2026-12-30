
let livres = [];

/* ===== ÉCHAPPEMENT HTML (anti-XSS) ===== */
function echapper(valeur) {
  return String(valeur ?? "").replace(/[&<>"']/g, c => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;"
  }[c]));
}

async function chargerLivres() {
    try {
        const reponse = await fetch('api/livres.php');
        livres = await reponse.json();
        appliquerFiltres();
    } catch (erreur) {
        console.error('Erreur de chargement :', erreur);
    }
}

document.addEventListener('DOMContentLoaded', async () => {
  await restaurerSession();
  chargerLivres();
});

async function restaurerSession() {
  try {
    const reponse = await fetch('auth/session.php');
    const data    = await reponse.json();
    if (!data.connecte || !data.utilisateur) return;

    utilisateur = data.utilisateur;
    afficherUtilisateurConnecte();

    const resaReponse = await fetch('api/mes_reservations.php');
    const resaData    = await resaReponse.json();
    reservations      = Array.isArray(resaData) ? resaData : [];
    mettreAJourBadge();
    rendreMesReservations();
  } catch (erreur) {
    console.error('Erreur de restauration de session :', erreur);
  }
}

function afficherUtilisateurConnecte() {
  const initiales = ((utilisateur.prenom[0] || "") + (utilisateur.nom[0] || "")).toUpperCase();
  document.getElementById("zone-utilisateur").innerHTML = `
    <div class="user-connecte">
      <div class="user-avatar">${echapper(initiales)}</div>
      <span>${echapper(utilisateur.prenom)} ${echapper(utilisateur.nom)}</span>
      <button class="btn-connexion" onclick="seDeconnecter()">Déconnexion</button>
    </div>`;
}

/* ===== ÉTAT DE L'APPLICATION ===== */
let reservations     = [];
let filtreGenre      = "Tous";
let filtreOrigine    = "Tous";
let filtreStatut     = "Tous";
let livreSelectionne = null;
let utilisateur      = null;

/* ===== RENDU DES CARTES ===== */
function rendreLivres(liste) {
  const grille = document.getElementById("grille-livres");
  const count  = document.getElementById("livres-count");
  count.textContent = liste.length + " livre" + (liste.length > 1 ? "s" : "");
  document.getElementById("stat-dispo").textContent =
    livres.filter(l => l.statut === "disponible").length;

  if (liste.length === 0) {
    grille.innerHTML = `
      <div class="etat-vide">
        <div class="etat-vide-icone">&#128269;</div>
        <h3>Aucun livre ne correspond à votre recherche</h3>
        <p>Essayez d'autres mots-clés ou modifiez les filtres.</p>
      </div>`;
    return;
  }

  grille.innerHTML = liste.map((l, i) => {
    const deja = reservations.find(r => r.id === l.id);
    const peutReserver = l.statut === "disponible" && !deja;
    const badgeClass = l.statut === "disponible" ? "disponible"
                     : l.statut === "reserve"    ? "reserve"
                                                 : "indisponible";
    const badgeTexte = l.statut === "disponible" ? "Disponible"
                     : l.statut === "reserve"    ? "Réservé"
                                                 : "Indisponible";
    const initiales = l.titre.split(" ").slice(0, 2).map(m => m[0]).join("").toUpperCase();
    const etoiles = "★".repeat(Math.floor(l.note)) + (l.note % 1 >= 0.5 ? "½" : "");

    return `<div class="livre-carte" style="animation-delay:${(i % 24) * 0.03}s">
      <div class="livre-couverture" style="background:${l.couleur}">
        <span class="livre-badge ${badgeClass}">${deja ? "Réservé" : badgeTexte}</span>
        <span class="livre-origine">${l.origine === "Africaine" ? "Afrique" : "France"}</span>
        ${initiales}
      </div>
      <div class="livre-info">
        <div class="livre-genre">${echapper(l.genre)}</div>
        <div class="livre-titre">${echapper(l.titre)}</div>
        <div class="livre-auteur">${echapper(l.auteur)}</div>
        <div class="livre-synopsis">${echapper(l.synopsis)}</div>
        <div class="livre-pied">
          <div>
            <button class="btn-synopsis" onclick="ouvrirSynopsis(${l.id})">Résumé</button>
            <span class="livre-note">${etoiles} ${l.note}</span>
          </div>
          <button class="btn-reserver" ${peutReserver ? "" : "disabled"}
            onclick="ouvrirReservation(${l.id})">${deja ? "Réservé" : "Réserver"}</button>
        </div>
      </div>
    </div>`;
  }).join("");
}

/* ===== FILTRES ===== */
function appliquerFiltres() {
  const q = document.getElementById("search-input").value.trim().toLowerCase();
  document.getElementById("btn-clear").classList.toggle("visible", q.length > 0);

  let liste = livres;
  if (filtreGenre    !== "Tous") liste = liste.filter(l => l.genre    === filtreGenre);
  if (filtreOrigine  !== "Tous") liste = liste.filter(l => l.origine  === filtreOrigine);
  if (filtreStatut   !== "Tous") liste = liste.filter(l => l.statut   === filtreStatut);
  if (q) liste = liste.filter(l =>
    l.titre.toLowerCase().includes(q) ||
    l.auteur.toLowerCase().includes(q) ||
    l.synopsis.toLowerCase().includes(q)
  );
  rendreLivres(liste);
}

function effacerRecherche() {
  document.getElementById("search-input").value = "";
  document.getElementById("btn-clear").classList.remove("visible");
  appliquerFiltres();
}

function setGenre(val, el) {
  filtreGenre = val;
  document.querySelectorAll("#filtres-genre .filtre-tag").forEach(t => t.classList.remove("active"));
  el.classList.add("active");
  appliquerFiltres();
}

function setOrigine(val, el) {
  filtreOrigine = val;
  document.querySelectorAll("#filtres-origine .filtre-tag").forEach(t => t.classList.remove("active"));
  el.classList.add("active");
  appliquerFiltres();
}

function setStatut(val, el) {
  filtreStatut = val;
  document.querySelectorAll("#filtres-statut .filtre-tag").forEach(t => t.classList.remove("active"));
  el.classList.add("active");
  appliquerFiltres();
}



/* ===== CONNEXION ===== */
function ouvrirConnexion() {
  document.getElementById("modal-connexion").classList.add("ouvert");
  document.body.style.overflow = "hidden";
}

async function seConnecter() {
    const nom    = document.getElementById("co-nom") ? document.getElementById("co-nom").value.trim() : "";
    const prenom = document.getElementById("co-prenom") ? document.getElementById("co-prenom").value.trim() : "";
    const email  = document.getElementById("co-email").value.trim();
    const mdp    = document.getElementById("co-mdp").value;

    // Réinitialisation des erreurs
    ["err-co-nom","err-co-prenom","err-co-email","err-co-mdp"].forEach(id => {
        const el = document.getElementById(id);
        if (el) el.textContent = "";
    });

    // Validation des champs principaux
    if (!nom) {
        document.getElementById("err-co-nom").textContent = "Le nom est obligatoire.";
        return;
    }
    if (!prenom) {
        document.getElementById("err-co-prenom").textContent = "Le prénom est obligatoire.";
        return;
    }
    if (!email) {
        document.getElementById("err-co-email").textContent = "L'adresse e-mail est obligatoire.";
        return;
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email)) {
        document.getElementById("err-co-email").textContent = "Format d'e-mail invalide. Exemple : nom@gmail.com";
        return;
    }
    if (!mdp) {
        document.getElementById("err-co-mdp").textContent = "Le mot de passe est obligatoire.";
        return;
    }

    try {
        const response = await fetch('auth/connexion_user.php', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ nom, prenom, email, motdepasse: mdp })
        });

        const resultat = await response.json();

        if (!resultat.succes) {
            // Le serveur indique le champ fautif : email, mdp, nom ou prenom
            const champ = resultat.champ || 'mdp';
            const cible = document.getElementById("err-co-" + champ) || document.getElementById("err-co-mdp");
            cible.textContent = resultat.message;
            return;
        }

        // 1. ADMINISTRATEUR -> redirection vers le tableau de bord admin
        if (resultat.estAdmin || resultat.role === 'admin' || resultat.redirect === 'administrateur/admin.php') {
            window.location.href = resultat.redirect || 'administrateur/admin.php';
            return;
        }

        // 2. UTILISATEUR -> reste sur index.html (sa page) et espace utilisateur mis à jour
        utilisateur = resultat.utilisateur;
        afficherUtilisateurConnecte();

        try {
            const resaReponse = await fetch('api/mes_reservations.php');
            const resaData    = await resaReponse.json();
            reservations      = Array.isArray(resaData) ? resaData : [];
        } catch (e) {
            reservations = [];
        }

        mettreAJourBadge();
        rendreMesReservations();
        fermerModal("modal-connexion");
        affToast("succes", "Connexion réussie", "Bienvenue, " + utilisateur.prenom + " !");

    } catch (erreur) {
        document.getElementById("err-co-mdp").textContent = "Erreur serveur.";
        console.error(erreur);
    }
}
/* ===== INSCRIPTION ===== */
function ouvrirInscription() {
  fermerModal("modal-connexion");
  document.getElementById("modal-inscription").classList.add("ouvert");
  document.body.style.overflow = "hidden";
}

async function inscrireUtilisateur() {
  const nom    = document.getElementById("ins-nom").value.trim();
  const prenom = document.getElementById("ins-prenom").value.trim();
  const email  = document.getElementById("ins-email").value.trim();
  const tel    = document.getElementById("ins-tel").value.trim();
  const mdp    = document.getElementById("ins-mdp").value;
  const mdp2   = document.getElementById("ins-mdp2").value;

  // Réinitialiser les messages et styles
  ["ins-nom","ins-prenom","ins-email","ins-tel","ins-mdp","ins-mdp2"].forEach(fid => {
    const el = document.getElementById(fid);
    if (el) el.classList.remove("invalide", "valide");
    affErreur("err-" + fid, "");
  });

  let ok = true;

  if (!nom) { affErreur("err-ins-nom", "Le nom est obligatoire."); ok = false; }
  if (!prenom) { affErreur("err-ins-prenom", "Le prénom est obligatoire."); ok = false; }

  if (!email) {
    affErreur("err-ins-email", "L'adresse e-mail est obligatoire."); ok = false;
  } else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    affErreur("err-ins-email", "Format invalide. Exemple : merci@email.com"); ok = false;
  }

  if (tel && !/^[\+\d][\d\s\-\.]{6,19}$/.test(tel)) {
    affErreur("err-ins-tel", "Numéro invalide. Exemple : +225 07 00 00 00 00"); ok = false;
  }

  if (!mdp || mdp.length < 6) {
    affErreur("err-ins-mdp", "Le mot de passe doit contenir au moins 6 caractères."); ok = false;
  }
  if (mdp2 !== mdp) {
    affErreur("err-ins-mdp2", "Les mots de passe ne correspondent pas."); ok = false;
  }

  if (!ok) {
    affToast("erreur", "Formulaire incomplet", "Veuillez corriger les erreurs indiquées.");
    return;
  }

  let resultat;
  try {
    const reponse = await fetch('auth/inscription.php', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ nom, prenom, email, tel, mdp })
    });
    resultat = await reponse.json();
  } catch (erreur) {
    console.error(erreur);
    affToast("erreur", "Erreur serveur", "Impossible de créer le compte. Réessayez.");
    return;
  }

  if (!resultat.succes) {
    affErreur("err-ins-email", resultat.message);
    affToast("erreur", "Inscription impossible", resultat.message);
    return;
  }

  fermerModal("modal-inscription");
  affToast("succes", "Compte créé", resultat.message);

  // Pré-remplir le formulaire de connexion pour faciliter la connexion
  document.getElementById("co-nom").value    = nom;
  document.getElementById("co-prenom").value = prenom;
  document.getElementById("co-email").value  = email;
  document.getElementById("co-mdp").value    = "";
  document.getElementById("modal-connexion").classList.add("ouvert");
  document.body.style.overflow = "hidden";
  document.getElementById("co-mdp").focus();
}


async function seDeconnecter() {
  try {
    await fetch('auth/deconnexion.php', { method: 'POST' });
  } catch (e) {
    console.error(e);
  }

  utilisateur = null;
  reservations = [];

  document.getElementById("zone-utilisateur").innerHTML =
    `<button class="btn-connexion" onclick="ouvrirConnexion()">Se connecter</button>`;

  const nomEl = document.getElementById("f-nom");
  if (nomEl) nomEl.value = "";

  mettreAJourBadge();
  rendreMesReservations();
  appliquerFiltres();
  affToast("erreur", "Déconnexion", "Vous avez été déconnecté.");
}

/* ===== SYNOPSIS ===== */
function ouvrirSynopsis(id) {
  const l = livres.find(b => b.id === id);
  if (!l) return;
  livreSelectionne = l;

  document.getElementById("syn-genre").textContent  = l.genre + " — " + l.origine;
  document.getElementById("syn-titre").textContent  = l.titre;
  document.getElementById("syn-auteur").textContent = l.auteur;
  document.getElementById("syn-texte").textContent  = l.synopsis;
  document.getElementById("syn-initiales").textContent =
    l.titre.split(" ").slice(0,2).map(m=>m[0]).join("").toUpperCase();
  document.getElementById("syn-couleur").style.background = l.couleur;

  const badge = document.getElementById("syn-statut-badge");
  const etoiles = "★".repeat(Math.floor(l.note)) + (l.note % 1 >= 0.5 ? "½" : "");
  badge.className = "badge-statut " + l.statut;
  badge.textContent = l.statut === "disponible" ? "Disponible" : l.statut === "reserve" ? "Réservé" : "Indisponible";
  document.getElementById("syn-note").textContent = etoiles + " " + l.note + "/5";

  // Afficher ISBN, naissance, décès
  const vie = l.deces
    ? l.naissance + " — " + l.deces + " (décédé)"
    : l.naissance + " — vivant(e)";
  document.getElementById("syn-isbn").textContent    = l.isbn || "—";
  document.getElementById("syn-naissance").textContent = vie;

  const btnReserver = document.getElementById("syn-btn-reserver");
  const deja = reservations.find(r => r.id === id);
  if (l.statut !== "disponible" || deja) {
    btnReserver.disabled = true;
    btnReserver.textContent = deja ? "Déjà réservé" : "Non disponible";
  } else {
    btnReserver.disabled = false;
    btnReserver.textContent = "Réserver ce livre";
  }

  document.getElementById("modal-synopsis").classList.add("ouvert");
  document.body.style.overflow = "hidden";
}

function reserverDepuisSynopsis() {
  fermerModal("modal-synopsis");
  if (livreSelectionne) ouvrirReservation(livreSelectionne.id);
}

/* ===== RÉSERVATION ===== */
function ouvrirReservation(id) {
  // Un seul livre à la fois : un utilisateur connecté qui a déjà un emprunt
  // en cours doit d'abord rendre le précédent
  if (utilisateur && reservations.length > 0) {
    affToast("erreur", "Emprunt impossible",
      "Vous avez déjà un livre emprunté. Rendez-le avant d'en emprunter un autre.");
    return;
  }
  const l = livres.find(b => b.id === id);
  if (!l || l.statut !== "disponible" || reservations.find(r => r.id === id)) return;
  livreSelectionne = l;

  const initiales = l.titre.split(" ").slice(0,2).map(m=>m[0]).join("").toUpperCase();
  document.getElementById("apercu-initiales").textContent = initiales;
  document.getElementById("apercu-couleur").style.background = l.couleur;
  document.getElementById("apercu-titre").textContent  = l.titre;
  document.getElementById("apercu-auteur").textContent = l.auteur;

  if (utilisateur) {
    document.getElementById("f-nom").value    = utilisateur.nom;
    document.getElementById("f-prenom").value = utilisateur.prenom;
    if (utilisateur.email) document.getElementById("f-email").value = utilisateur.email;
    if (utilisateur.tel)   document.getElementById("f-tel").value   = utilisateur.tel;
  }

  const auj = new Date().toISOString().split("T")[0];
  document.getElementById("f-date-emprunt").min   = auj;
  document.getElementById("f-date-emprunt").value = auj;
  // Date de retour par défaut : 14 jours après
  const defRetour = new Date(); defRetour.setDate(defRetour.getDate() + 14);
  document.getElementById("f-date-retour").min   = auj;
  document.getElementById("f-date-retour").value = defRetour.toISOString().split("T")[0];

  document.getElementById("modal-resa").classList.add("ouvert");
  document.body.style.overflow = "hidden";
}

/* ===== VALIDATION ===== */
function affErreur(id, msg) {
  const el = document.getElementById(id);
  if (el) el.textContent = msg;
}

function majInput(id, invalide) {
  const el = document.getElementById(id);
  if (!el) return;
  el.classList.toggle("invalide", invalide);
  el.classList.toggle("valide",   !invalide && el.value.trim() !== "");
}

function validerChamp(champ) {
  if (champ === "nom") {
    const v = document.getElementById("f-nom").value.trim();
    if (!v)                              { affErreur("err-nom","Le nom est obligatoire."); majInput("f-nom",true); }
    else if (/\d/.test(v))               { affErreur("err-nom","Le nom ne doit pas contenir de chiffres."); majInput("f-nom",true); }
    else if (!/^[a-zA-ZÀ-ÿ\s'\-]+$/.test(v)){ affErreur("err-nom","Lettres uniquement."); majInput("f-nom",true); }
    else                                 { affErreur("err-nom",""); majInput("f-nom",false); }
  }
  if (champ === "prenom") {
    const v = document.getElementById("f-prenom").value.trim();
    if (!v)                              { affErreur("err-prenom","Le prénom est obligatoire."); majInput("f-prenom",true); }
    else if (/\d/.test(v))               { affErreur("err-prenom","Le prénom ne doit pas contenir de chiffres."); majInput("f-prenom",true); }
    else if (!/^[a-zA-ZÀ-ÿ\s'\-]+$/.test(v)){ affErreur("err-prenom","Lettres uniquement."); majInput("f-prenom",true); }
    else                                 { affErreur("err-prenom",""); majInput("f-prenom",false); }
  }
  if (champ === "email") {
    const v = document.getElementById("f-email").value.trim();
    const regex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!v)                  { affErreur("err-email","L'adresse e-mail est obligatoire."); majInput("f-email",true); }
    else if (/^\d+$/.test(v)){ affErreur("err-email","L'e-mail ne peut pas être que des chiffres."); majInput("f-email",true); }
    else if (!regex.test(v)) { affErreur("err-email","Format invalide. Exemple : merci@email.com"); majInput("f-email",true); }
    else                     { affErreur("err-email",""); majInput("f-email",false); }
  }
  if (champ === "mdp") {
    const v = document.getElementById("f-mdp").value;
    if (!v)          { affErreur("err-mdp","Le mot de passe est obligatoire."); majInput("f-mdp",true); }
    else if (v.length < 6) { affErreur("err-mdp","Le mot de passe doit contenir au moins 6 caractères."); majInput("f-mdp",true); }
    else             { affErreur("err-mdp",""); majInput("f-mdp",false); }
  }
  if (champ === "tel") {
    const v = document.getElementById("f-tel").value.trim();
    const regex = /^[\+\d][\d\s\-\.]{6,19}$/;
    if (!v)              { affErreur("err-tel","Le numéro de téléphone est obligatoire."); majInput("f-tel",true); }
    else if (!regex.test(v)){ affErreur("err-tel","Numéro invalide. Exemple : +225 07 00 00 00 00"); majInput("f-tel",true); }
    else                 { affErreur("err-tel",""); majInput("f-tel",false); }
  }
  if (champ === "date-emprunt") {
    const v = document.getElementById("f-date-emprunt").value;
    if (!v) { affErreur("err-date-emprunt","La date d'emprunt est obligatoire."); majInput("f-date-emprunt",true); }
    else    { affErreur("err-date-emprunt",""); majInput("f-date-emprunt",false);
              // Recalculer la date de retour si elle est renseignée
              validerChamp("date-retour"); }
  }
  if (champ === "date-retour") {
    const emprunt = document.getElementById("f-date-emprunt").value;
    const retour  = document.getElementById("f-date-retour").value;
    if (!retour) { affErreur("err-date-retour","La date de retour est obligatoire."); majInput("f-date-retour",true); }
    else if (emprunt && retour <= emprunt) { affErreur("err-date-retour","La date de retour doit être après la date d'emprunt."); majInput("f-date-retour",true); }
    else  { affErreur("err-date-retour",""); majInput("f-date-retour",false); }
  }
}

/* Afficher / masquer le mot de passe */
function toggleMdp() {
  const input = document.getElementById("f-mdp");
  const btn   = document.getElementById("btn-voir-mdp");
  if (input.type === "password") {
    input.type = "text";
    btn.innerHTML = "&#128064;";
    btn.title = "Masquer";
  } else {
    input.type = "password";
    btn.innerHTML = "&#128065;";
    btn.title = "Afficher";
  }
}

async function confirmerReservation() {
  // Si l'utilisateur est connecté, ses infos viennent de la session :
  // seules les dates sont à vérifier (et le mot de passe n'est pas demandé).
  const champs = ["date-emprunt", "date-retour"];
  if (!utilisateur) champs.push("nom", "prenom", "email", "mdp", "tel");
  champs.forEach(validerChamp);

  const nom         = document.getElementById("f-nom").value.trim();
  const prenom      = document.getElementById("f-prenom").value.trim();
  const email       = document.getElementById("f-email").value.trim();
  const mdp         = document.getElementById("f-mdp").value;
  const tel         = document.getElementById("f-tel").value.trim();
  const dateEmprunt = document.getElementById("f-date-emprunt").value;
  const dateRetour  = document.getElementById("f-date-retour").value;

  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  const telRegex   = /^[\+\d][\d\s\-\.]{6,19}$/;

  const nomOk    = nom    && !/\d/.test(nom)    && /^[a-zA-ZÀ-ÿ\s'\-]+$/.test(nom);
  const prenomOk = prenom && !/\d/.test(prenom) && /^[a-zA-ZÀ-ÿ\s'\-]+$/.test(prenom);
  const emailOk  = email  && emailRegex.test(email);
  const mdpOk    = mdp    && mdp.length >= 6;
  const telOk    = tel    && telRegex.test(tel);
  const dateOk   = dateEmprunt && dateRetour && dateRetour > dateEmprunt;

  const infosOk = utilisateur ? true : (nomOk && prenomOk && emailOk && mdpOk && telOk);

  if (!infosOk || !dateOk) {
    affToast("erreur", "Formulaire incomplet", "Veuillez corriger les erreurs indiquées.");
    return;
  }

  // Envoi vers PHP
  let resultat;
  try {
    const reponse = await fetch('api/reserver.php', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
          nom, prenom, email, mdp: mdp, tel,
          idLivre:     livreSelectionne.id,
          dateEmprunt: dateEmprunt,
          dateRetour:  dateRetour
      })
    });
    resultat = await reponse.json();
  } catch (erreur) {
    console.error(erreur);
    affToast("erreur", "Erreur serveur", "Impossible d'enregistrer la réservation. Réessayez.");
    return;
  }

  if (!resultat.succes) {
      affToast("erreur", "Erreur", resultat.message);
      return;
  }

  // Mettre à jour l'affichage local
  reservations.push({
      idReservation: resultat.idReservation,
      id:      livreSelectionne.id,
      titre:   livreSelectionne.titre,
      auteur:  livreSelectionne.auteur,
      couleur: livreSelectionne.couleur,
      nom, prenom, email, tel,
      dateEmprunt: new Date(dateEmprunt).toLocaleDateString("fr-FR"),
      dateRetour:  new Date(dateRetour).toLocaleDateString("fr-FR"),
  });
  fermerModal("modal-resa");
  mettreAJourBadge();
  appliquerFiltres();
  affToast("succes", "Réservation confirmée",
    `"${livreSelectionne.titre}" réservé du ${new Date(dateEmprunt).toLocaleDateString("fr-FR")} au ${new Date(dateRetour).toLocaleDateString("fr-FR")}.`);
  rendreMesReservations();
}

/* ===== ANNULER UNE RÉSERVATION ===== */
async function annulerReservation(idReservation) {
  const resa = reservations.find(r => r.idReservation === idReservation);

  let resultat;
  try {
    const reponse = await fetch('api/annuler_reservation.php', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ idReservation })
    });
    resultat = await reponse.json();
  } catch (erreur) {
    console.error(erreur);
    affToast("erreur", "Erreur serveur", "Impossible d'annuler la réservation. Réessayez.");
    return;
  }

  if (!resultat.succes) {
    affToast("erreur", "Erreur", resultat.message || "Annulation impossible.");
    return;
  }

  reservations = reservations.filter(r => r.idReservation !== idReservation);
  mettreAJourBadge();
  appliquerFiltres();
  rendreMesReservations();
  if (resa) affToast("erreur", "Réservation annulée", `"${resa.titre}" a été retiré de vos réservations.`);
}


/* ===== PAGE RÉSERVATIONS ===== */
function rendreMesReservations() {
  const liste = document.getElementById("liste-reservations");
  const count = document.getElementById("resa-count-label");
  count.textContent = reservations.length + " réservation" + (reservations.length > 1 ? "s" : "");

  if (reservations.length === 0) {
    liste.innerHTML = `
      <div class="etat-vide">
        <div class="etat-vide-icone">&#128218;</div>
        <h3>Aucune réservation en cours</h3>
        <p>Parcourez le catalogue et réservez un livre pour commencer.</p>
      </div>`;
    return;
  }

   liste.innerHTML = reservations.map(r => {
    const initiales = String(r.titre || "").split(" ").slice(0,2).map(m=>m[0]).join("").toUpperCase();
    return `
    <div class="resa-carte">
      <div class="resa-couverture" style="background:${echapper(r.couleur)}">${echapper(initiales)}</div>
      <div class="resa-info">
        <div class="resa-titre">${echapper(r.titre)}</div>
        <div class="resa-auteur">${echapper(r.auteur)}</div>
        <div class="resa-meta">
          <span>Nom : <strong>${echapper(r.nom)} ${echapper(r.prenom)}</strong></span>
          <span>Email : <strong>${echapper(r.email)}</strong></span>
          <span>Tél : <strong>${echapper(r.tel)}</strong></span>
          <span>Emprunt : <strong>${echapper(r.dateEmprunt)}</strong></span>
          <span>Retour : <strong>${echapper(r.dateRetour)}</strong></span>
        </div>
      </div>
      <span class="badge-statut reserve">En attente</span>
      <button class="btn-annuler-resa" onclick="annulerReservation(${Number(r.idReservation)})">Annuler</button>
    </div>`;
  }).join("");
}

/* ===== MODALES ===== */
function fermerModal(id) {
  document.getElementById(id).classList.remove("ouvert");
  document.body.style.overflow = "";
  if (id === "modal-resa") {
    // Vider tous les champs du formulaire
    ["f-nom","f-prenom","f-email","f-mdp","f-tel","f-date-emprunt","f-date-retour"].forEach(fid => {
      const el = document.getElementById(fid);
      if (el) { el.value = ""; el.classList.remove("invalide","valide"); }
    });

    // Si connecté, pré-remplir les informations du compte
    if (utilisateur) {
      document.getElementById("f-nom").value    = utilisateur.nom || "";
      document.getElementById("f-prenom").value = utilisateur.prenom || "";
      document.getElementById("f-email").value  = utilisateur.email || "";
      document.getElementById("f-tel").value    = utilisateur.tel || "";
    }
    // Remettre le mot de passe en mode masqué
    const mdpEl = document.getElementById("f-mdp");
    const btnMdp = document.getElementById("btn-voir-mdp");
    if (mdpEl) mdpEl.type = "password";
    if (btnMdp) { btnMdp.innerHTML = "&#128065;"; btnMdp.title = "Afficher"; }
    // Effacer tous les messages d'erreur
    ["err-nom","err-prenom","err-email","err-mdp","err-tel","err-date-emprunt","err-date-retour"]
      .forEach(eid => affErreur(eid,""));
  }
    if (id === "modal-connexion") {
    ["co-nom","co-prenom","co-email","co-mdp"].forEach(cid => {
      const el = document.getElementById(cid);
      if (el) { el.value = ""; el.classList.remove("invalide","valide"); }
    });
    ["err-co-nom","err-co-prenom","err-co-email","err-co-mdp"].forEach(eid => affErreur(eid,""));
  }
    if (id === "modal-inscription") {
    ["ins-nom","ins-prenom","ins-email","ins-tel","ins-mdp","ins-mdp2"].forEach(fid => {
      const el = document.getElementById(fid);
      if (el) { el.value = ""; el.classList.remove("invalide","valide"); }
    });
    ["err-ins-nom","err-ins-prenom","err-ins-email","err-ins-tel","err-ins-mdp","err-ins-mdp2"]
      .forEach(eid => affErreur(eid,""));
  }
}

function fermerModalOverlay(e, id) {
  if (e.target === document.getElementById(id)) fermerModal(id);
}

/* ===== BADGE ===== */
function mettreAJourBadge() {
  document.getElementById("badge-resa").textContent     = reservations.length;
  document.getElementById("stat-resa-count").textContent = reservations.length;
}

/* ===== TOASTS ===== */
function affToast(type, titre, msg) {
  const container = document.getElementById("toasts");
  const t = document.createElement("div");
  t.className = "toast " + type;
    t.innerHTML = `
    <span class="toast-icone">${type === "succes" ? "&#10003;" : "&#10005;"}</span>
    <div class="toast-contenu"><strong>${echapper(titre)}</strong><span>${echapper(msg)}</span></div>`;
  setTimeout(() => {
    t.style.opacity = "0"; t.style.transform = "translateX(30px)"; t.style.transition = "0.3s";
    setTimeout(() => t.remove(), 300);
  }, 4000);
}

/* ===== NAVIGATION ===== */
function afficherPage(page, btn) {
  document.querySelectorAll(".page").forEach(p => p.classList.remove("active"));
  document.querySelectorAll(".nav-btn").forEach(b => b.classList.remove("active"));
  document.getElementById("page-" + page).classList.add("active");
  btn.classList.add("active");
  if (page === "reservations") rendreMesReservations();
}

