<?php
// Vérifier que l'admin est bien connecté
session_start();
if (empty($_SESSION['admin_connecte'])) {
    header('Location: ../index.html');
    exit;
}

require_once '../configuration/Connexion.php';

// Jeton anti-CSRF pour le bouton « Marquer retourné »
if (empty($_SESSION['csrf_admin'])) {
    $_SESSION['csrf_admin'] = bin2hex(random_bytes(32));
}
$csrf = $_SESSION['csrf_admin'];

// Nom de l'admin connecté (stocké en session à la connexion)
$adminNom = trim((isset($_SESSION['prenom']) ? $_SESSION['prenom'] : '') . ' ' . (isset($_SESSION['nom']) ? $_SESSION['nom'] : ''));
if ($adminNom === '') {
    $adminNom = 'Administrateur';
}

try {
    // ── Statistiques ──────────────────────────────────────────
    $totalLivres   = (int)$pdo->query("SELECT COUNT(*) FROM LIVRE")->fetchColumn();
    $totalUsers    = (int)$pdo->query("SELECT COUNT(*) FROM UTILISATEUR")->fetchColumn();
    $totalEmprunts = (int)$pdo->query("SELECT COUNT(*) FROM RESERVATION WHERE Statut_Reservation = 'En attente'")->fetchColumn();
    $dispos        = (int)$pdo->query("SELECT COUNT(*) FROM EXEMPLAIRE WHERE Etat_Exemplaire = 'disponible'")->fetchColumn();

    // ── Livres actuellement empruntés ─────────────────────────
    $emprunts = $pdo->query("
        SELECT
            r.Id_Reservation        AS id,
            r.Date_Reservation      AS date_emprunt,
            r.Limite_Reservation    AS date_retour,
            u.Id_Utilisateur        AS id_utilisateur,
            u.Nom_Utilisateur       AS nom,
            u.Prenom_Utilisateur    AS prenom,
            u.Email_Utilisateur     AS email,
            u.Telephone_Utilisateur AS tel,
            l.Titre_Livre           AS titre,
            l.Isbn_Livre            AS isbn,
            e.Id_Exemplaire         AS exemplaire
        FROM RESERVATION r
        JOIN UTILISATEUR u ON r.Id_Utilisateur = u.Id_Utilisateur
        JOIN EXEMPLAIRE  e ON r.Id_Exemplaire  = e.Id_Exemplaire
        JOIN LIVRE       l ON e.Id_Livre       = l.Id_Livre
        WHERE r.Statut_Reservation = 'En attente'
        ORDER BY r.Date_Reservation DESC
    ")->fetchAll(PDO::FETCH_ASSOC);

} catch (PDOException $e) {
    error_log('administrateur/admin.php : ' . $e->getMessage());
    die('Erreur serveur, veuillez réessayer.');
}

function afficherDate($valeur, $avecHeure = false) {
    if (!$valeur) return '—';
    $ts = strtotime($valeur);
    if (!$ts) return '—';
    return date($avecHeure ? 'd/m/Y H:i' : 'd/m/Y', $ts);
}
?>
<!DOCTYPE html>
<html lang="fr">
<head>
  <meta charset="UTF-8"/>
  <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
  <title>BiblioTec — Tableau de bord</title>
  <style>
    * { margin:0; padding:0; box-sizing:border-box; }
    body { font-family: Arial, sans-serif; background:#f4f6f9; color:#333; }

    /* ── Header ── */
    header {
      background:#1F4E79; color:#fff;
      padding:16px 32px;
      display:flex; justify-content:space-between; align-items:center; gap:16px;
      flex-wrap:wrap;
    }
    header h1 { font-size:1.4rem; }
    header span { font-size:0.9rem; opacity:0.85; }
    .btn-deconnexion {
      background:#C00000; color:#fff;
      border:none; padding:8px 16px;
      border-radius:6px; cursor:pointer; font-size:0.9rem;
    }
    .btn-deconnexion:hover { background:#a00000; }

    /* ── Contenu ── */
    main { max-width:1250px; margin:32px auto; padding:0 16px; }

    /* ── Messages ── */
    .message {
      padding:12px 16px; border-radius:8px; margin-bottom:20px;
      font-size:0.9rem; font-weight:bold;
    }
    .message.ok    { background:#E2EFDA; color:#375623; border:1px solid #b7d7a8; }
    .message.erreur{ background:#FDE7E7; color:#9b1c1c; border:1px solid #f3b5b5; }

    /* ── Stats ── */
    .stats {
      display:grid;
      grid-template-columns: repeat(4, 1fr);
      gap:16px; margin-bottom:32px;
    }
    .stat-carte {
      background:#fff; border-radius:10px;
      padding:24px; text-align:center;
      box-shadow:0 2px 8px rgba(0,0,0,0.08);
      border-top:4px solid #1F4E79;
    }
    .stat-carte.verte  { border-top-color:#375623; }
    .stat-carte.orange { border-top-color:#C55A11; }
    .stat-carte.rouge  { border-top-color:#C00000; }
    .stat-nombre { font-size:2.5rem; font-weight:bold; color:#1F4E79; }
    .stat-carte.verte  .stat-nombre { color:#375623; }
    .stat-carte.orange .stat-nombre { color:#C55A11; }
    .stat-carte.rouge  .stat-nombre { color:#C00000; }
    .stat-label { font-size:0.9rem; color:#666; margin-top:6px; }

    /* ── Tableau ── */
    .section-titre {
      font-size:1.2rem; font-weight:bold;
      color:#1F4E79; margin-bottom:16px;
    }
    .table-wrap { overflow-x:auto; border-radius:10px; }
    table {
      width:100%; border-collapse:collapse;
      background:#fff; border-radius:10px;
      overflow:hidden;
      box-shadow:0 2px 8px rgba(0,0,0,0.08);
      min-width:980px;
    }
    thead { background:#1F4E79; color:#fff; }
    th, td { padding:12px 14px; text-align:left; font-size:0.88rem; vertical-align:middle; }
    tbody tr:nth-child(even) { background:#f8f9fb; }
    tbody tr:hover { background:#eef3f8; }
    .sous-info { display:block; font-size:0.78rem; color:#777; margin-top:3px; }
    .badge {
      display:inline-block;
      padding:4px 10px; border-radius:20px;
      font-size:0.78rem; font-weight:bold;
    }
    .badge.retard { background:#FDE7E7; color:#9b1c1c; margin-left:6px; }
    .btn-retour {
      background:#375623; color:#fff;
      border:none; padding:8px 12px;
      border-radius:6px; cursor:pointer; font-size:0.82rem;
      white-space:nowrap;
    }
    .btn-retour:hover { background:#2b441b; }
    .vide { text-align:center; padding:40px; color:#999; background:#fff; border-radius:10px; box-shadow:0 2px 8px rgba(0,0,0,0.08); }
  </style>
</head>
<body>

<header>
  <div>
    <h1>BiblioTec — Tableau de bord</h1>
    <span>Espace administrateur — <?= htmlspecialchars($adminNom) ?></span>
  </div>
  <form method="POST" action="deconnexion.php">
    <button class="btn-deconnexion" type="submit">Se déconnecter</button>
  </form>
</header>

<main>

  <?php if (isset($_GET['ok']) && $_GET['ok'] === 'retour'): ?>
    <div class="message ok">Le retour a bien été enregistré. Le livre est de nouveau disponible.</div>
  <?php elseif (isset($_GET['erreur'])): ?>
    <div class="message erreur">Action impossible. Le retour n'a pas pu être enregistré.</div>
  <?php endif; ?>

  <!-- Statistiques -->
  <div class="stats">
    <div class="stat-carte">
      <div class="stat-nombre"><?= $totalLivres ?></div>
      <div class="stat-label">Livres au catalogue</div>
    </div>
    <div class="stat-carte verte">
      <div class="stat-nombre"><?= $dispos ?></div>
      <div class="stat-label">Exemplaires disponibles</div>
    </div>
    <div class="stat-carte orange">
      <div class="stat-nombre"><?= $totalEmprunts ?></div>
      <div class="stat-label">Livres empruntés</div>
    </div>
    <div class="stat-carte rouge">
      <div class="stat-nombre"><?= $totalUsers ?></div>
      <div class="stat-label">Utilisateurs inscrits</div>
    </div>
  </div>

  <!-- Tableau des emprunts en cours -->
  <p class="section-titre">Livres actuellement empruntés</p>

  <?php if (empty($emprunts)): ?>
    <div class="vide">Aucun livre emprunté pour le moment.</div>
  <?php else: ?>
  <div class="table-wrap">
    <table>
      <thead>
        <tr>
          <th>#</th>
          <th>Livre</th>
          <th>Exemplaire</th>
          <th>Emprunteur</th>
          <th>Email</th>
          <th>Téléphone</th>
          <th>Date d'emprunt</th>
          <th>Date de retour prévue</th>
          <th>Action</th>
        </tr>
      </thead>
      <tbody>
        <?php foreach ($emprunts as $r): ?>
          <?php $enRetard = strtotime($r['date_retour']) < time(); ?>
          <tr>
            <td><?= (int)$r['id'] ?></td>
            <td>
              <strong><?= htmlspecialchars($r['titre']) ?></strong>
              <span class="sous-info">ISBN : <?= htmlspecialchars($r['isbn']) ?></span>
            </td>
            <td>n° <?= (int)$r['exemplaire'] ?></td>
            <td>
              <strong><?= htmlspecialchars($r['prenom'] . ' ' . $r['nom']) ?></strong>
              <span class="sous-info">Utilisateur n° <?= (int)$r['id_utilisateur'] ?></span>
            </td>
            <td><?= htmlspecialchars($r['email']) ?></td>
            <td><?= htmlspecialchars($r['tel'] !== null && $r['tel'] !== '' ? $r['tel'] : '—') ?></td>
            <td><?= afficherDate($r['date_emprunt'], true) ?></td>
            <td>
              <?= afficherDate($r['date_retour']) ?>
              <?php if ($enRetard): ?><span class="badge retard">En retard</span><?php endif; ?>
            </td>
            <td>
              <form method="POST" action="retourner.php" onsubmit="return confirm('Confirmer le retour de ce livre ?');">
                <input type="hidden" name="csrf" value="<?= htmlspecialchars($csrf) ?>">
                <input type="hidden" name="idReservation" value="<?= (int)$r['id'] ?>">
                <button type="submit" class="btn-retour">Marquer retourné</button>
              </form>
            </td>
          </tr>
        <?php endforeach; ?>
      </tbody>
    </table>
  </div>
  <?php endif; ?>

</main>

</body>
</html>