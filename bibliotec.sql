-- phpMyAdmin SQL Dump
-- version 5.2.3
-- https://www.phpmyadmin.net/
--
-- Hôte : 127.0.0.1:3306
-- Généré le : ven. 16 oct. 2026 à 08:45
-- Version du serveur : 8.4.7
-- Version de PHP : 8.3.28

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Base de données : `bibliotec`
--

DELIMITER $$
--
-- Procédures
--
DROP PROCEDURE IF EXISTS `sp_ajouter_auteur`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_ajouter_auteur` (IN `p_nom` VARCHAR(50), IN `p_prenom` VARCHAR(50), IN `p_nat` VARCHAR(50), IN `p_date_naiss` DATE, IN `p_date_deces` DATE)   BEGIN
    INSERT INTO AUTEUR (Nom_Auteur, Prenom_Auteur, Nationalite_Auteur, DateNaissance_Auteur, DateDeces_Auteur)
    VALUES (p_nom, p_prenom, p_nat, p_date_naiss, p_date_deces);
END$$

DROP PROCEDURE IF EXISTS `sp_ajouter_categorie`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_ajouter_categorie` (IN `p_genre` VARCHAR(50))   BEGIN
    INSERT INTO CATEGORIE (Genre_Categorie) VALUES (p_genre);
END$$

DROP PROCEDURE IF EXISTS `sp_ajouter_emprunt`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_ajouter_emprunt` (IN `p_id_user` INT, IN `p_id_ex` INT)   BEGIN
    INSERT INTO EMPRUNT (DateDebut_Emprunt, DateRetourAtt_emprunt, DateRetourEffectif_Emprunt, Id_Utilisateur, Id_Exemplaire)
    VALUES (CURDATE(), DATE_ADD(CURDATE(), INTERVAL 21 DAY), NULL, p_id_user, p_id_ex);
    
    UPDATE EXEMPLAIRE SET Statut_Exemplaire = 'Emprunte' WHERE Id_Exemplaire = p_id_ex;
END$$

DROP PROCEDURE IF EXISTS `sp_ajouter_exemplaire`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_ajouter_exemplaire` (IN `p_etat` VARCHAR(20), IN `p_statut` VARCHAR(20), IN `p_id_livre` INT)   BEGIN
    INSERT INTO EXEMPLAIRE (Etat_Exemplaire, Statut_Exemplaire, Id_Livre) VALUES (p_etat, p_statut, p_id_livre);
END$$

DROP PROCEDURE IF EXISTS `sp_ajouter_livre`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_ajouter_livre` (IN `p_titre` VARCHAR(150), IN `p_isbn` VARCHAR(20), IN `p_annee` INT, IN `p_langue` VARCHAR(30), IN `p_id_aut` INT, IN `p_id_cat` INT)   BEGIN
    INSERT INTO LIVRE (Titre_Livre, ISBN_Livre, Annee_Livre, Langue_Livre, Id_Auteur, Id_Categorie) 
    VALUES (p_titre, p_isbn, p_annee, p_langue, p_id_aut, p_id_cat);
END$$

DROP PROCEDURE IF EXISTS `sp_ajouter_reservation`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_ajouter_reservation` (IN `p_date_res` DATETIME, IN `p_limite` DATETIME, IN `p_statut` VARCHAR(20), IN `p_id_user` INT, IN `p_id_ex` INT)   BEGIN
    INSERT INTO RESERVATION (Date_Reservation, Limite_Reservation, Statut_Reservation, Id_Utilisateur, Id_Exemplaire)
    VALUES (p_date_res, p_limite, p_statut, p_id_user, p_id_ex);
END$$

DROP PROCEDURE IF EXISTS `sp_ajouter_utilisateur`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_ajouter_utilisateur` (IN `p_nom` VARCHAR(50), IN `p_prenom` VARCHAR(50), IN `p_email` VARCHAR(100), IN `p_pwd` VARCHAR(255), IN `p_tel` VARCHAR(20), IN `p_role` VARCHAR(30))   BEGIN
    INSERT INTO UTILISATEUR (Nom_Utilisateur, Prenom_Utilisateur, Email_Utilisateur, Motdepasse_Utilisateur, Telephone_Utilisateur, Role_Utilisateur, DateInscription_Utilisateur)
    VALUES (p_nom, p_prenom, p_email, p_pwd, p_tel, p_role, CURDATE());
END$$

DROP PROCEDURE IF EXISTS `sp_cloturer_emprunt`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_cloturer_emprunt` (IN `p_id` INT)   BEGIN
    DECLARE v_id_ex INT;
    DECLARE v_retard INT;
    
    -- 1. Récupérer d'abord les infos de calcul avant modification
    SELECT Id_Exemplaire, DATEDIFF(CURDATE(), DateRetourAtt_emprunt) INTO v_id_ex, v_retard FROM EMPRUNT WHERE Id_emprunt = p_id;
    
    -- 2. Mettre à jour la date de retour réel
    UPDATE EMPRUNT SET DateRetourEffectif_Emprunt = CURDATE() WHERE Id_emprunt = p_id;
    
    -- 3. Remettre le livre physique en circulation
    UPDATE EXEMPLAIRE SET Statut_Exemplaire = 'Disponible' WHERE Id_Exemplaire = v_id_ex;
    
    -- 4. Si l'écart est positif, il y a infraction : création d'une amende financière
    IF v_retard > 0 THEN
        INSERT INTO PENALITE (Montant_Penalite, Motif_Penalite, Statut_Penalite, Id_Emprunt)
        VALUES (v_retard * 500, CONCAT('Retard de ', v_retard, ' jours'), 'Non paye', p_id);
    END IF;
END$$

DROP PROCEDURE IF EXISTS `sp_modifier_auteur`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_modifier_auteur` (IN `p_id` INT, IN `p_nom` VARCHAR(50), IN `p_prenom` VARCHAR(50), IN `p_nat` VARCHAR(50), IN `p_date_naiss` DATE, IN `p_date_deces` DATE)   BEGIN
    UPDATE AUTEUR 
    SET Nom_Auteur = p_nom, Prenom_Auteur = p_prenom, Nationalite_Auteur = p_nat, DateNaissance_Auteur = p_date_naiss, DateDeces_Auteur = p_date_deces
    WHERE Id_Auteur = p_id;
END$$

DROP PROCEDURE IF EXISTS `sp_modifier_categorie`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_modifier_categorie` (IN `p_id` INT, IN `p_genre` VARCHAR(50))   BEGIN
    UPDATE CATEGORIE SET Genre_Categorie = p_genre WHERE Id_Categorie = p_id;
END$$

DROP PROCEDURE IF EXISTS `sp_modifier_exemplaire`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_modifier_exemplaire` (IN `p_id` INT, IN `p_etat` VARCHAR(20), IN `p_statut` VARCHAR(20), IN `p_id_livre` INT)   BEGIN
    UPDATE EXEMPLAIRE SET Etat_Exemplaire = p_etat, Statut_Exemplaire = p_statut, Id_Livre = p_id_livre WHERE Id_Exemplaire = p_id;
END$$

DROP PROCEDURE IF EXISTS `sp_modifier_livre`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_modifier_livre` (IN `p_id_livre` INT, IN `p_titre` VARCHAR(150), IN `p_isbn` VARCHAR(20), IN `p_annee` INT, IN `p_langue` VARCHAR(30), IN `p_id_aut` INT, IN `p_id_cat` INT)   BEGIN
    UPDATE LIVRE 
    SET 
        Titre_Livre = p_titre,
        ISBN_Livre = p_isbn,
        Annee_Livre = p_annee,
        Langue_Livre = p_langue,
        Id_Auteur = p_id_aut,
        Id_Categorie = p_id_cat
    WHERE Id_Livre = p_id_livre;
END$$

DROP PROCEDURE IF EXISTS `sp_modifier_reservation`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_modifier_reservation` (IN `p_id` INT, IN `p_date_res` DATETIME, IN `p_limite` DATETIME, IN `p_statut` VARCHAR(20), IN `p_id_user` INT, IN `p_id_ex` INT)   BEGIN
    UPDATE RESERVATION 
    SET Date_Reservation = p_date_res, Limite_Reservation = p_limite, Statut_Reservation = p_statut, Id_Utilisateur = p_id_user, Id_Exemplaire = p_id_ex
    WHERE Id_Reservation = p_id;
END$$

DROP PROCEDURE IF EXISTS `sp_modifier_utilisateur`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_modifier_utilisateur` (IN `p_id` INT, IN `p_nom` VARCHAR(50), IN `p_prenom` VARCHAR(50), IN `p_email` VARCHAR(100), IN `p_tel` VARCHAR(20), IN `p_role` VARCHAR(30))   BEGIN
    UPDATE UTILISATEUR 
    SET Nom_Utilisateur = p_nom, Prenom_Utilisateur = p_prenom, Email_Utilisateur = p_email, Telephone_Utilisateur = p_tel, Role_Utilisateur = p_role
    WHERE Id_Utilisateur = p_id;
END$$

DROP PROCEDURE IF EXISTS `sp_supprimer_auteur`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_supprimer_auteur` (IN `p_id` INT)   BEGIN
    DELETE FROM AUTEUR WHERE Id_Auteur = p_id;
END$$

DROP PROCEDURE IF EXISTS `sp_supprimer_categorie`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_supprimer_categorie` (IN `p_id` INT)   BEGIN
    DELETE FROM CATEGORIE WHERE Id_Categorie = p_id;
END$$

DROP PROCEDURE IF EXISTS `sp_supprimer_emprunt`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_supprimer_emprunt` (IN `p_id` INT)   BEGIN
    DELETE FROM EMPRUNT WHERE Id_emprunt = p_id;
END$$

DROP PROCEDURE IF EXISTS `sp_supprimer_exemplaire`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_supprimer_exemplaire` (IN `p_id` INT)   BEGIN
    DELETE FROM EXEMPLAIRE WHERE Id_Exemplaire = p_id;
END$$

DROP PROCEDURE IF EXISTS `sp_supprimer_livre`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_supprimer_livre` (IN `p_id` INT)   BEGIN
    DELETE FROM LIVRE WHERE Id_Livre = p_id;
END$$

DROP PROCEDURE IF EXISTS `sp_supprimer_reservation`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_supprimer_reservation` (IN `p_id` INT)   BEGIN
    DELETE FROM RESERVATION WHERE Id_Reservation = p_id;
END$$

DROP PROCEDURE IF EXISTS `sp_supprimer_utilisateur`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_supprimer_utilisateur` (IN `p_id` INT)   BEGIN
    DELETE FROM UTILISATEUR WHERE Id_Utilisateur = p_id;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Structure de la table `auteur`
--

DROP TABLE IF EXISTS `auteur`;
CREATE TABLE IF NOT EXISTS `auteur` (
  `Id_Auteur` int NOT NULL AUTO_INCREMENT,
  `Nom_Auteur` varchar(100) NOT NULL,
  `Prenom_Auteur` varchar(100) DEFAULT NULL,
  `Nationalite_Auteur` varchar(50) DEFAULT NULL,
  `DateNaissance_Auteur` date DEFAULT NULL,
  `DateDeces_Auteur` date DEFAULT NULL,
  PRIMARY KEY (`Id_Auteur`)
) ENGINE=InnoDB AUTO_INCREMENT=149 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `auteur`
--

INSERT INTO `auteur` (`Id_Auteur`, `Nom_Auteur`, `Prenom_Auteur`, `Nationalite_Auteur`, `DateNaissance_Auteur`, `DateDeces_Auteur`) VALUES
(1, 'Camus', 'Albert', 'Française', '1913-11-07', '1960-01-04'),
(2, 'Hugo', 'Victor', 'Française', '1802-02-26', '1885-05-22'),
(3, 'Flaubert', 'Gustave', 'Française', '1821-12-12', '1880-05-08'),
(4, 'de Saint-Exupéry', 'Antoine', 'Française', '1900-06-29', '1944-07-31'),
(5, 'Dumas', 'Alexandre', 'Française', '1802-07-24', '1870-12-05'),
(6, 'Zola', 'Émile', 'Française', '1840-04-02', '1902-09-29'),
(7, 'Stendhal', '', 'Française', '1783-01-23', '1842-03-23'),
(8, 'de Maupassant', 'Guy', 'Française', '1850-08-05', '1893-07-06'),
(9, 'de Balzac', 'Honoré', 'Française', '1799-05-20', '1850-08-18'),
(10, 'Céline', 'Louis-Ferdinand', 'Française', '1894-05-27', '1961-07-01'),
(11, 'Rostand', 'Edmond', 'Française', '1868-04-01', '1918-12-02'),
(12, 'Proust', 'Marcel', 'Française', '1871-07-10', '1922-11-18'),
(13, 'Baudelaire', 'Charles', 'Française', '1821-04-09', '1867-08-31'),
(14, 'Voltaire', '', 'Française', '1694-11-21', '1778-05-30'),
(15, 'Sartre', 'Jean-Paul', 'Française', '1905-06-21', '1980-04-15'),
(16, 'Barbery', 'Muriel', 'Française', '1969-05-28', NULL),
(17, 'Houellebecq', 'Michel', 'Française', '1956-02-26', NULL),
(18, 'Sagan', 'Françoise', 'Française', '1935-06-21', '2004-09-24'),
(19, 'Begag', 'Azouz', 'Française', '1957-02-05', NULL),
(20, 'Guène', 'Faïza', 'Française', '1985-06-07', NULL),
(21, 'Orwell', 'George', 'Française', '1903-06-25', '1950-01-21'),
(22, 'Herbert', 'Frank', 'Française', '1920-10-08', '1986-02-11'),
(23, 'Huxley', 'Aldous', 'Française', '1894-07-26', '1963-11-22'),
(24, 'Bradbury', 'Ray', 'Française', '1920-08-22', '2012-06-05'),
(25, 'Werber', 'Bernard', 'Française', '1961-09-18', NULL),
(26, 'Rousseau', 'Jean-Jacques', 'Française', '1712-06-28', '1778-07-02'),
(27, 'de Montaigne', 'Michel', 'Française', '1533-02-28', '1592-09-13'),
(28, 'Lutz', 'Mark', 'Américaine', NULL, NULL),
(29, 'Cormen et al.', 'Thomas', 'Américaine', '1956-01-01', NULL),
(30, 'Kernighan et Ritchie', '', 'Française', NULL, NULL),
(31, 'Dowek', 'Gilles', 'Française', '1961-01-01', NULL),
(32, 'Nebra', 'Mathieu', 'Française', '1985-11-20', NULL),
(33, 'Haverbeke', 'Marijn', 'Française', '1984-01-01', NULL),
(34, 'Harari', 'Yuval Noah', 'Française', '1976-02-24', NULL),
(35, 'Stevenson', 'Robert Louis', 'Française', '1850-11-13', '1894-12-03'),
(36, 'Verne', 'Jules', 'Française', '1828-02-08', '1905-03-24'),
(37, 'Yourcenar', 'Marguerite', 'Française', '1903-06-08', '1987-12-17'),
(38, 'Duras', 'Marguerite', 'Française', '1914-04-04', '1996-03-03'),
(39, 'de Laclos', 'Choderlos', 'Française', '1741-10-18', '1803-09-05'),
(40, 'Alain-Fournier', '', 'Française', '1886-10-03', '1914-09-22'),
(41, 'Gide', 'André', 'Française', '1869-11-22', '1951-02-19'),
(42, 'Mauriac', 'François', 'Française', '1885-10-11', '1970-09-01'),
(43, 'Yousafzai', 'Malala', 'Française', '1997-07-12', NULL),
(44, 'Isaacson', 'Walter', 'Américaine', '1952-05-20', NULL),
(45, 'Dumont', 'René', 'Française', '1904-03-13', '2001-06-18'),
(46, 'Mas', 'Victoria', 'Française', '1987-01-01', NULL),
(47, 'Delacourt', 'Grégoire', 'Française', '1960-07-26', NULL),
(48, 'de Vigan', 'Delphine', 'Française', '1966-03-01', NULL),
(49, 'Slimani', 'Leïla', 'Française', '1981-10-03', NULL),
(50, 'Modiano', 'Patrick', 'Française', '1945-07-30', NULL),
(51, 'Carrère', 'Emmanuel', 'Française', '1957-12-09', NULL),
(52, 'Littell', 'Jonathan', 'Française', '1967-10-10', NULL),
(53, 'Nothomb', 'Amélie', 'Française', '1966-07-09', NULL),
(54, 'Damasio', 'Alain', 'Française', '1969-08-01', NULL),
(55, 'Fournier', 'Jean-Louis', 'Française', '1938-12-19', NULL),
(56, 'Martin', 'Robert C.', 'Française', '1952-12-05', NULL),
(57, 'Hunt et Thomas', '', 'Française', NULL, NULL),
(58, 'Gang of Four', '', 'Française', NULL, NULL),
(59, 'Goodfellow et al.', 'Ian', 'Française', NULL, NULL),
(60, 'Elmasri', 'Ramez', 'Française', '1950-10-20', NULL),
(61, 'Gary', 'Romain', 'Française', '1914-05-21', '1980-12-02'),
(62, 'Bourdouxhe', 'Madeleine', 'Française', '1906-09-25', '1996-04-17'),
(63, 'Ernaux', 'Annie', 'Française', '1940-09-01', NULL),
(64, 'Kourouma', 'Ahmadou', 'Ivoirienne', '1927-11-24', '2003-12-11'),
(65, 'Bâ', 'Mariama', 'Sénégalaise', '1929-04-17', '1981-08-17'),
(66, 'Kane', 'Cheikh Hamidou', 'Sénégalaise', '1928-04-02', NULL),
(67, 'Sembène', 'Ousmane', 'Sénégalaise', '1923-01-01', '2007-06-09'),
(68, 'Laye', 'Camara', 'Guinéenne', '1928-01-01', '1980-02-04'),
(69, 'Niane', 'Djibril Tamsir', 'Guinéenne', '1932-01-09', '2021-03-08'),
(70, 'Ouologuem', 'Yambo', 'Malienne', '1940-08-22', '2017-10-14'),
(71, 'Boni', 'Nazi', 'Burkinabè', '1909-07-01', '1969-05-16'),
(72, 'Dadié', 'Bernard', 'Ivoirienne', '1916-01-10', '2019-03-09'),
(73, 'Adiaffi', 'Jean-Marie', 'Ivoirienne', '1941-01-01', '1999-11-15'),
(74, 'Tadjo', 'Véronique', 'Ivoirienne', '1955-07-21', NULL),
(75, 'Keïta', 'Fatou', 'Ivoirienne', '1965-01-01', NULL),
(76, 'Diome', 'Fatou', 'Sénégalaise', '1968-01-01', NULL),
(77, 'Oyono', 'Ferdinand', 'Camerounaise', '1929-09-14', '2010-06-10'),
(78, 'Beti', 'Mongo', 'Camerounaise', '1932-06-30', '2001-10-08'),
(79, 'Miano', 'Léonora', 'Camerounaise', '1973-03-12', NULL),
(80, 'Mabanckou', 'Alain', 'Congolaise', '1966-02-24', NULL),
(81, 'Achebe', 'Chinua', 'Nigériane', '1930-11-16', '2013-03-21'),
(82, 'Adichie', 'Chimamanda Ngozi', 'Nigériane', '1977-09-15', NULL),
(83, 'wa Thiong\'o', 'Ngũgĩ', 'Kényane', '1938-01-05', NULL),
(84, 'Paton', 'Alan', 'Sud-africaine', '1903-01-11', '1988-04-12'),
(85, 'Coetzee', 'J.M.', 'Sud-africaine', '1940-02-09', NULL),
(86, 'Yacine', 'Kateb', 'Algérienne', '1929-08-02', '1989-10-28'),
(87, 'Feraoun', 'Mouloud', 'Algérienne', '1913-03-08', '1962-03-15'),
(88, 'Djebar', 'Assia', 'Algérienne', '1936-06-30', '2015-02-06'),
(89, 'Ben Jelloun', 'Tahar', 'Marocaine', '1947-12-01', NULL),
(90, 'Choukri', 'Mohamed', 'Marocaine', '1935-07-15', '2003-11-15'),
(91, 'Boudjedra', 'Rachid', 'Algérienne', '1941-09-05', NULL),
(92, 'Senghor', 'Léopold Sédar', 'Sénégalaise', '1906-10-09', '2001-12-20'),
(93, 'Césaire', 'Aimé', 'Martiniquaise', '1913-06-26', '2008-04-17'),
(94, 'Fanon', 'Frantz', 'Martiniquaise', '1925-07-20', '0000-00-00'),
(95, 'Davidson', 'Basil', 'Britannique', '1914-11-09', '2010-07-09'),
(96, 'Kapuściński', 'Ryszard', 'Polonaise', '1932-03-04', '2007-01-23'),
(97, 'Diop', 'Birago', 'Sénégalaise', '1906-12-11', '1989-11-25'),
(98, 'Hampâté Bâ', 'Amadou', 'Malienne', '1901-01-01', '1991-05-15'),
(99, 'Boubacar Diop', 'Boris', 'Sénégalaise', '1946-10-23', NULL),
(100, 'Goyémidé', 'Étienne', 'Centrafricaine', '1942-01-01', '1997-01-01'),
(101, 'Monénembo', 'Tierno', 'Guinéenne', '1947-07-21', NULL),
(102, 'Nokan', 'Charles', 'Ivoirienne', '1936-12-25', '2022-11-01'),
(103, 'Chamoiseau', 'Patrick', 'Martiniquaise', '1953-12-03', NULL),
(104, 'Mernissi', 'Fatima', 'Marocaine', '1940-09-27', '2015-11-30'),
(105, 'Mengestu', 'Dinaw', 'Éthiopienne', '1978-06-30', NULL),
(106, 'Schwarz-Bart', 'Simone', 'Guadeloupéenne', '1938-01-08', NULL),
(107, 'Zobel', 'Joseph', 'Martiniquaise', '1915-04-26', '2006-06-17'),
(108, 'Amadou Amal', 'Djaïli', 'Camerounaise', '1975-01-01', NULL),
(109, 'N\'Sondé', 'Wilfried', 'Congolaise', '1968-01-01', NULL),
(110, 'Courtemanche', 'Gil', 'Canadienne', '1943-08-18', '2011-08-18'),
(111, 'Baenga', 'Bolya', 'Congolaise', '1955-03-15', '2011-07-28'),
(112, 'Cliff', 'Michelle', 'Jamaïcaine', '1946-11-02', '2016-06-12'),
(113, 'Gatore', 'Gilbert', 'Rwandais', '1981-01-01', NULL),
(114, 'Waberi', 'Abdourahman', 'Djiboutienne', '1965-07-20', NULL),
(115, 'Lopès', 'Henri', 'Congolaise', '1937-09-12', '2023-11-02'),
(116, 'Liking', 'Werewere', 'Camerounaise', '1950-05-01', NULL),
(117, 'Pliya', 'Jean', 'Béninoise', '1931-07-21', '2015-05-14'),
(118, 'Bhêly-Quenum', 'Olympe', 'Béninoise', '1928-09-20', NULL),
(119, 'Fournier', 'Henri-Alban', 'Française', '1886-10-03', '1914-09-22'),
(120, 'Kwamé', 'Nkrumah', 'Ghanéenne', '1909-09-21', '1972-04-27'),
(121, 'Chrétien', 'Jean-Pierre', 'Française', '1937-01-01', NULL),
(122, 'Prunier', 'Gérard', 'Française', '1942-01-01', NULL),
(123, 'N\'da', 'François d\'Assise', 'Ivoirienne', NULL, NULL),
(143, 'Guébo', 'Josué Yoroba', 'Ivoirienne', '1972-07-21', NULL),
(144, 'Koné', 'Amadou', 'Ivoirienne', '1953-07-07', NULL),
(145, 'Sallman', 'Jean-Michel', 'Française', '1949-08-16', NULL),
(146, 'Carcopino', 'Jérôme', 'Française', '1970-03-17', NULL),
(147, 'Knuth', 'Donald Ervin', 'Américaine', '1938-01-10', NULL),
(148, 'Laakmann', 'Gayle', 'Américaine', '1982-01-01', NULL);

-- --------------------------------------------------------

--
-- Structure de la table `categorie`
--

DROP TABLE IF EXISTS `categorie`;
CREATE TABLE IF NOT EXISTS `categorie` (
  `Id_Categorie` int NOT NULL AUTO_INCREMENT,
  `Genre_Categorie` varchar(50) NOT NULL,
  PRIMARY KEY (`Id_Categorie`)
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `categorie`
--

INSERT INTO `categorie` (`Id_Categorie`, `Genre_Categorie`) VALUES
(1, 'Roman'),
(2, 'Science-fiction'),
(3, 'Histoire'),
(4, 'Philosophie'),
(5, 'Informatique'),
(6, 'Biographie'),
(7, 'Conte'),
(8, 'Poésie'),
(9, 'Théâtre'),
(10, 'Essai');

-- --------------------------------------------------------

--
-- Structure de la table `emprunt`
--

DROP TABLE IF EXISTS `emprunt`;
CREATE TABLE IF NOT EXISTS `emprunt` (
  `Id_Emprunt` int NOT NULL AUTO_INCREMENT,
  `DateDebut_Emprunt` date NOT NULL,
  `DateRetour_Emprunt` date NOT NULL,
  `DateRetourEffectif_Emprunt` date DEFAULT NULL,
  `Id_Utilisateur` int NOT NULL,
  `Id_Exemplaire` int NOT NULL,
  PRIMARY KEY (`Id_Emprunt`),
  KEY `emprunt_ibfk_2` (`Id_Exemplaire`),
  KEY `emprunt_ibfk_1` (`Id_Utilisateur`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- --------------------------------------------------------

--
-- Structure de la table `exemplaire`
--

DROP TABLE IF EXISTS `exemplaire`;
CREATE TABLE IF NOT EXISTS `exemplaire` (
  `Id_Exemplaire` int NOT NULL AUTO_INCREMENT,
  `Etat_Exemplaire` enum('disponible','indisponible','réservé') NOT NULL DEFAULT 'disponible',
  `Id_Livre` int NOT NULL,
  PRIMARY KEY (`Id_Exemplaire`),
  KEY `exemplaire_ibfk_1` (`Id_Livre`)
) ENGINE=InnoDB AUTO_INCREMENT=210 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `exemplaire`
--

INSERT INTO `exemplaire` (`Id_Exemplaire`, `Etat_Exemplaire`, `Id_Livre`) VALUES
(1, 'indisponible', 11),
(3, 'indisponible', 7),
(4, 'réservé', 38),
(5, 'réservé', 159),
(6, 'réservé', 91),
(7, 'réservé', 108),
(8, 'réservé', 98),
(9, 'réservé', 85),
(10, 'réservé', 56),
(11, 'réservé', 211),
(12, 'réservé', 28),
(13, 'réservé', 166),
(14, 'réservé', 20),
(15, 'réservé', 3),
(16, 'réservé', 64),
(17, 'réservé', 59),
(18, 'réservé', 143),
(19, 'réservé', 70),
(20, 'réservé', 47),
(21, 'réservé', 16),
(22, 'réservé', 103),
(23, 'réservé', 43),
(24, 'disponible', 26),
(25, 'disponible', 79),
(26, 'disponible', 212),
(27, 'disponible', 77),
(28, 'disponible', 146),
(29, 'disponible', 90),
(30, 'disponible', 73),
(31, 'disponible', 10),
(32, 'disponible', 71),
(33, 'disponible', 23),
(34, 'disponible', 61),
(35, 'disponible', 93),
(36, 'disponible', 18),
(37, 'disponible', 180),
(38, 'disponible', 161),
(39, 'disponible', 113),
(40, 'disponible', 155),
(41, 'disponible', 54),
(42, 'disponible', 104),
(43, 'disponible', 118),
(44, 'disponible', 80),
(45, 'disponible', 53),
(46, 'disponible', 15),
(47, 'disponible', 157),
(48, 'disponible', 158),
(49, 'disponible', 94),
(50, 'disponible', 81),
(51, 'disponible', 27),
(52, 'disponible', 139),
(53, 'disponible', 121),
(54, 'disponible', 125),
(55, 'réservé', 6),
(56, 'disponible', 39),
(57, 'disponible', 76),
(58, 'disponible', 97),
(59, 'disponible', 129),
(60, 'disponible', 36),
(61, 'disponible', 40),
(62, 'disponible', 107),
(63, 'disponible', 25),
(64, 'disponible', 142),
(65, 'disponible', 102),
(66, 'disponible', 218),
(67, 'disponible', 219),
(68, 'disponible', 220),
(69, 'disponible', 140),
(70, 'disponible', 14),
(71, 'disponible', 46),
(72, 'disponible', 114),
(73, 'disponible', 31),
(74, 'disponible', 87),
(75, 'disponible', 49),
(76, 'disponible', 229),
(77, 'disponible', 67),
(79, 'disponible', 117),
(80, 'disponible', 106),
(81, 'disponible', 131),
(82, 'disponible', 102),
(83, 'disponible', 167),
(84, 'disponible', 236),
(85, 'disponible', 237),
(86, 'disponible', 19),
(87, 'disponible', 86),
(88, 'disponible', 149),
(89, 'disponible', 119),
(90, 'disponible', 170),
(91, 'disponible', 164),
(92, 'disponible', 144),
(93, 'disponible', 245),
(94, 'disponible', 89),
(95, 'disponible', 68),
(96, 'disponible', 249),
(97, 'disponible', 83),
(98, 'disponible', 251),
(99, 'disponible', 151),
(100, 'disponible', 5),
(101, 'disponible', 33),
(102, 'disponible', 52),
(103, 'disponible', 24),
(104, 'disponible', 122),
(105, 'disponible', 37),
(106, 'disponible', 88),
(107, 'disponible', 128),
(108, 'disponible', 65),
(109, 'disponible', 4),
(110, 'disponible', 135),
(111, 'disponible', 156),
(112, 'disponible', 11),
(113, 'disponible', 50),
(114, 'disponible', 8),
(115, 'disponible', 111),
(116, 'disponible', 270),
(117, 'disponible', 110),
(118, 'disponible', 272),
(119, 'disponible', 273),
(120, 'disponible', 62),
(121, 'disponible', 169),
(122, 'disponible', 116),
(123, 'disponible', 198),
(124, 'disponible', 48),
(125, 'disponible', 133),
(126, 'disponible', 95),
(127, 'disponible', 34),
(128, 'disponible', 17),
(129, 'disponible', 30),
(130, 'réservé', 2),
(131, 'disponible', 105),
(132, 'disponible', 22),
(133, 'disponible', 163),
(134, 'disponible', 41),
(135, 'disponible', 9),
(136, 'disponible', 126),
(137, 'disponible', 112),
(138, 'disponible', 100),
(139, 'disponible', 13),
(140, 'disponible', 21),
(141, 'disponible', 148),
(142, 'réservé', 1),
(143, 'disponible', 173),
(144, 'disponible', 120),
(145, 'disponible', 42),
(146, 'disponible', 109),
(147, 'disponible', 168),
(148, 'disponible', 69),
(149, 'disponible', 82),
(150, 'disponible', 74),
(151, 'disponible', 7),
(152, 'disponible', 60),
(153, 'disponible', 284),
(154, 'disponible', 285),
(155, 'disponible', 286),
(156, 'disponible', 287),
(157, 'disponible', 154),
(158, 'disponible', 147),
(159, 'disponible', 172),
(160, 'disponible', 55),
(161, 'disponible', 96),
(162, 'disponible', 134),
(163, 'disponible', 153),
(164, 'disponible', 75),
(165, 'disponible', 35),
(166, 'disponible', 44),
(167, 'disponible', 123),
(168, 'disponible', 137),
(169, 'disponible', 99),
(170, 'disponible', 152),
(171, 'disponible', 162),
(172, 'disponible', 132),
(173, 'disponible', 51),
(174, 'disponible', 57),
(175, 'disponible', 138),
(176, 'disponible', 66),
(177, 'disponible', 160),
(178, 'disponible', 32),
(179, 'disponible', 72),
(180, 'disponible', 101),
(181, 'disponible', 130),
(182, 'disponible', 136),
(183, 'disponible', 150),
(184, 'disponible', 171),
(185, 'disponible', 63),
(186, 'disponible', 145),
(187, 'disponible', 12),
(188, 'disponible', 78),
(189, 'disponible', 58),
(190, 'disponible', 165),
(191, 'disponible', 92),
(192, 'disponible', 288),
(193, 'disponible', 289),
(194, 'disponible', 290),
(195, 'disponible', 291),
(196, 'disponible', 292),
(197, 'disponible', 293),
(198, 'disponible', 294),
(199, 'disponible', 296),
(200, 'disponible', 297),
(201, 'disponible', 298),
(202, 'disponible', 299),
(203, 'disponible', 300),
(204, 'disponible', 301),
(205, 'disponible', 302),
(206, 'disponible', 303),
(207, 'disponible', 304),
(208, 'disponible', 305),
(209, 'disponible', 306);

-- --------------------------------------------------------

--
-- Structure de la table `livre`
--

DROP TABLE IF EXISTS `livre`;
CREATE TABLE IF NOT EXISTS `livre` (
  `Id_Livre` int NOT NULL,
  `Titre_Livre` varchar(150) NOT NULL,
  `Isbn_Livre` varchar(20) NOT NULL,
  `AnneePublication_Livre` int DEFAULT NULL,
  `Langue_Livre` varchar(30) DEFAULT 'Français',
  `Id_Auteur` int NOT NULL,
  `Id_Categorie` int NOT NULL,
  PRIMARY KEY (`Id_Livre`),
  UNIQUE KEY `Isbn_Livre` (`Isbn_Livre`),
  KEY `Id_Auteur` (`Id_Auteur`),
  KEY `Id_Categorie` (`Id_Categorie`),
  KEY `idx_titre` (`Titre_Livre`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `livre`
--

INSERT INTO `livre` (`Id_Livre`, `Titre_Livre`, `Isbn_Livre`, `AnneePublication_Livre`, `Langue_Livre`, `Id_Auteur`, `Id_Categorie`) VALUES
(1, 'L\'Étranger', '978-2070360024', 1942, 'Français', 1, 1),
(2, 'Les Misérables', '978-2070409747', 1862, 'Français', 2, 1),
(3, 'Madame Bovary', '978-2070405237', 1856, 'Français', 3, 1),
(4, 'Le Petit Prince', '978-2070612758', 1943, 'Français', 4, 1),
(5, 'Le Comte de Monte-Cristo', '978-2070407675', 1844, 'Français', 5, 1),
(6, 'Germinal', '978-2070409891', 1885, 'Français', 6, 1),
(7, 'Notre-Dame de Paris', '978-2070402281', 1831, 'Français', 2, 1),
(8, 'Le Rouge et le Noir', '978-2070402298', 1830, 'Français', 7, 1),
(9, 'Les Trois Mousquetaires', '978-2070407682', 1844, 'Français', 5, 1),
(10, 'Bel-Ami', '978-2070407699', 1885, 'Français', 8, 1),
(11, 'Le Père Goriot', '978-2070409754', 1835, 'Français', 9, 1),
(12, 'Voyage au bout de la nuit', '978-2070364428', 1932, 'Français', 10, 1),
(13, 'L\'Éducation sentimentale', '978-2070405244', 1869, 'Français', 3, 1),
(14, 'L\'Assommoir', '978-2070409907', 1877, 'Français', 6, 1),
(15, 'Cyrano de Bergerac', '978-2070400034', 1897, 'Français', 11, 9),
(16, 'À la Recherche du Temps Perdu', '978-2070380381', 1913, 'Français', 12, 1),
(17, 'Les Fleurs du Mal', '978-2070405107', 1857, 'Français', 13, 8),
(18, 'Candide', '978-2070360345', 1759, 'Français', 14, 4),
(19, 'La Nausée', '978-2070360390', 1938, 'Français', 15, 4),
(20, 'Le Mythe de Sisyphe', '978-2070360321', 1942, 'Français', 1, 4),
(21, 'L\'Élégance du hérisson', '978-2070348732', 2006, 'Français', 16, 1),
(22, 'Les Particules élémentaires', '978-2080677150', 1998, 'Français', 17, 1),
(23, 'Bonjour tristesse', '978-2266155998', 1954, 'Français', 18, 1),
(24, 'Le Gone du Chaâba', '978-2020286817', 1986, 'Français', 19, 1),
(25, 'Kiffe kiffe demain', '978-2013222716', 2004, 'Français', 20, 1),
(26, '1984', '978-2070402267', 1949, 'Français', 21, 2),
(27, 'Dune', '978-2266155516', 1965, 'Français', 22, 2),
(28, 'Le Meilleur des Mondes', '978-2266126622', 1932, 'Français', 23, 2),
(29, 'Fahrenheit 451', '978-2253003236', 1953, 'Français', 24, 2),
(30, 'Les Fourmis', '978-2253063544', 1991, 'Français', 25, 2),
(31, 'L\'Empire des Anges', '978-2253150534', 2000, 'Français', 25, 2),
(32, 'Thanatonautes', '978-2253072225', 1994, 'Français', 25, 2),
(33, 'Le Contrat social', '978-2080700599', 1762, 'Français', 26, 4),
(34, 'Les Essais', '978-2070404452', 1580, 'Français', 27, 4),
(35, 'Python 3', '978-2746086203', 2013, 'Français', 28, 5),
(36, 'Introduction aux Algorithmes', '978-2100574261', 1990, 'Français', 29, 5),
(37, 'Le Langage C', '978-2100052202', 1978, 'Français', 30, 5),
(38, 'Algorithmique', '978-2746219663', 2004, 'Français', 31, 5),
(39, 'HTML5 et CSS3', '978-2212134377', 2013, 'Français', 32, 5),
(40, 'JavaScript : Les bases', '978-2746086204', 2014, 'Français', 33, 5),
(41, 'Les Soleils des indépendances', '978-2020478632', 1970, 'Français', 64, 1),
(42, 'Monnè, outrages et défis', '978-2020138987', 1990, 'Français', 64, 1),
(43, 'Allah n\'est pas obligé', '978-2020424509', 2000, 'Français', 64, 1),
(44, 'Quand on refuse on dit non', '978-2020610445', 2004, 'Français', 64, 1),
(45, 'Une si longue lettre', '978-2266155608', 1979, 'Français', 65, 1),
(46, 'L\'Aventure ambiguë', '978-2266154687', 1961, 'Français', 66, 1),
(47, 'Xala', '978-2081223462', 1973, 'Français', 67, 1),
(48, 'Les Bouts de bois de Dieu', '978-2081223455', 1960, 'Français', 67, 1),
(49, 'L\'Enfant noir', '978-2266155530', 1953, 'Français', 68, 1),
(50, 'Le Regard du Roi', '978-2266155547', 1954, 'Français', 68, 1),
(51, 'Soundjata ou l\'épopée mandingue', '978-2266155554', 1960, 'Français', 69, 3),
(52, 'Le Devoir de violence', '978-2020120159', 1968, 'Français', 70, 1),
(53, 'Crépuscule du temps anciens', '978-2266155639', 1962, 'Français', 71, 1),
(54, 'Climbié', '978-2266155653', 1956, 'Français', 72, 1),
(55, 'Patron de New York', '978-2266155677', 1964, 'Français', 72, 1),
(56, 'La Carte d\'identité', '978-2266155691', 1980, 'Français', 73, 1),
(57, 'Sous la cendre le feu', '978-2266155714', 1998, 'Français', 74, 1),
(58, 'À vol d\'oiseau', '978-2266155738', 1986, 'Français', 74, 1),
(59, 'Rebelle', '978-2266155752', 1998, 'Français', 75, 1),
(60, 'Le Ventre de l\'Atlantique', '978-2253158011', 2003, 'Français', 76, 1),
(61, 'Bons baisers de Dakar', '978-2253158028', 2006, 'Français', 76, 1),
(62, 'Le Vieux Nègre et la Médaille', '978-2081223400', 1956, 'Français', 77, 1),
(63, 'Une vie de boy', '978-2081223417', 1956, 'Français', 77, 1),
(64, 'Mission terminée', '978-2081223424', 1957, 'Français', 78, 1),
(65, 'Le Pauvre Christ de Bomba', '978-2081223431', 1956, 'Français', 78, 1),
(66, 'Tels des astres éteints', '978-2266205832', 2008, 'Français', 79, 1),
(67, 'L\'Intérieur de la nuit', '978-2266184549', 2005, 'Français', 79, 1),
(68, 'La Saison de l\'ombre', '978-2266258074', 2013, 'Français', 79, 1),
(69, 'Mémoire de porc-épic', '978-2020822657', 2006, 'Français', 80, 1),
(70, 'Verre cassé', '978-2020682855', 2005, 'Français', 80, 1),
(71, 'Black Bazar', '978-2020964173', 2009, 'Français', 80, 1),
(72, 'Things Fall Apart', '978-0385474542', 1958, 'Anglais', 81, 1),
(73, 'Arrow of God', '978-0385014809', 1964, 'Anglais', 81, 1),
(74, 'No Longer at Ease', '978-0385474528', 1960, 'Anglais', 81, 1),
(75, 'Purple Hibiscus', '978-1616202415', 2003, 'Anglais', 82, 1),
(76, 'Half of a Yellow Sun', '978-1400095209', 2006, 'Anglais', 82, 1),
(77, 'Americanah', '978-0307455925', 2013, 'Anglais', 82, 1),
(78, 'Weep Not, Child', '978-0143107385', 1964, 'Anglais', 83, 1),
(79, 'A Grain of Wheat', '978-0143107378', 1967, 'Anglais', 83, 1),
(80, 'Cry, the Beloved Country', '978-0743262170', 1948, 'Anglais', 84, 1),
(81, 'Disgrace', '978-0140296402', 1999, 'Anglais', 85, 1),
(82, 'Nedjma', '978-2020006323', 1956, 'Français', 86, 1),
(83, 'La Terre et le sang', '978-2020006354', 1953, 'Français', 87, 1),
(84, 'Le Fils du pauvre', '978-2020006347', 1954, 'Français', 87, 1),
(85, 'L\'Amour, la fantasia', '978-2207238202', 1985, 'Français', 88, 1),
(86, 'La Nuit sacrée', '999-0000000086', 1987, 'Français', 89, 1),
(87, 'L\'Enfant de sable', '999-0000000087', 1985, 'Français', 89, 1),
(88, 'Le Pain nu', '999-0000000088', 1972, 'Français', 90, 1),
(89, 'La Répudiation', '999-0000000089', 1969, 'Français', 91, 1),
(90, 'Anthologie de la poésie nègre', '999-0000000090', 1948, 'Français', 92, 8),
(91, 'Chants d\'ombre', '999-0000000091', 1945, 'Français', 92, 8),
(92, 'Éthiopiques', '999-0000000092', 1956, 'Français', 92, 8),
(93, 'Cahier d\'un retour au pays natal', '999-0000000093', 1939, 'Français', 93, 8),
(94, 'Discours sur le colonialisme', '999-0000000094', 1950, 'Français', 93, 10),
(95, 'Les Damnés de la Terre', '999-0000000095', 1961, 'Français', 94, 10),
(96, 'Peau noire, masques blancs', '999-0000000096', 1952, 'Français', 94, 10),
(97, 'Histoire de l\'Afrique noire', '999-0000000097', 1972, 'Français', 69, 3),
(98, 'De la traite des Noirs', '999-0000000098', 1998, 'Français', 95, 3),
(99, 'Sapiens', '999-0000000099', 2011, 'Français', 34, 3),
(100, 'Long Walk to Freedom', '999-0000000100', 1994, 'Anglais', 96, 6),
(101, 'Thomas Sankara s\'exprime', '999-0000000101', 1988, 'Français', 97, 6),
(102, 'Kwame Nkrumah', '999-0000000102', 1973, 'Français', 95, 6),
(103, 'Ébène', '999-0000000103', 1998, 'Français', 96, 6),
(104, 'Contes d\'Amadou Koumba', '999-0000000104', 1947, 'Français', 97, 7),
(105, 'Les Nouveaux Contes d\'Amadou', '999-0000000105', 1954, 'Français', 97, 7),
(106, 'L\'Os de Mor Lam', '999-0000000106', 1974, 'Français', 97, 7),
(107, 'Kaidara', '999-0000000107', 1969, 'Français', 98, 7),
(108, 'Contes du Bénin', '999-0000000108', 1980, 'Français', 99, 7),
(109, 'Murambi, le livre des ossements', '999-0000000109', 2000, 'Français', 99, 1),
(110, 'Le Temps de Tamango', '999-0000000110', 1981, 'Français', 99, 1),
(111, 'Le Silence de la forêt', '999-0000000111', 1983, 'Français', 100, 1),
(112, 'Les Écailles du ciel', '999-0000000112', 1986, 'Français', 101, 1),
(113, 'Cinéma', '999-0000000113', 1997, 'Français', 101, 1),
(114, 'L\'Aîné des orphelins', '999-0000000114', 2000, 'Français', 101, 1),
(115, 'En attendant le vote des bêtes sauvages', '999-0000000115', 1998, 'Français', 64, 1),
(116, 'Les Arbres en parlent encore', '999-0000000116', 2008, 'Français', 74, 1),
(117, 'L\'Ombilic du monde', '999-0000000117', 1975, 'Français', 102, 1),
(118, 'Crache de sang', '999-0000000118', 1970, 'Français', 102, 9),
(119, 'La Peste', '999-0000000119', 1947, 'Français', 1, 1),
(120, 'L\'Île au trésor', '999-0000000120', 1883, 'Français', 35, 1),
(121, 'Femmes du Maghreb', '999-0000000121', 1995, 'Français', 103, 10),
(122, 'Le Harem politique', '999-0000000122', 1987, 'Français', 103, 10),
(123, 'Rêves de femmes', '999-0000000123', 1994, 'Français', 103, 1),
(124, 'L\'Islam et la Démocratie', '999-0000000124', 1999, 'Français', 103, 10),
(125, 'Frontières', '999-0000000125', 2005, 'Français', 62, 1),
(126, 'Les belles choses que porte le ciel', '999-0000000126', 2007, 'Français', 62, 1),
(127, 'La Saison des ombres', '999-0000000127', 2002, 'Français', 112, 1),
(128, 'Le Passé devant soi', '999-0000000128', 2004, 'Français', 113, 1),
(129, 'Ici commence la nuit', '999-0000000129', 2006, 'Français', 114, 1),
(130, 'Transit', '999-0000000130', 2008, 'Français', 114, 1),
(131, 'La Carte et le territoire', '999-0000000131', 2010, 'Français', 17, 1),
(132, 'Soumission', '999-0000000132', 2015, 'Français', 17, 1),
(133, 'Les Cendres du ciel', '999-0000000133', 2010, 'Français', 114, 1),
(134, 'Pourquoi écrire', '999-0000000134', 2001, 'Français', 115, 10),
(135, 'Le Pleurer-Rire', '999-0000000135', 1982, 'Français', 115, 1),
(136, 'Tribaliques', '999-0000000136', 1971, 'Français', 115, 1),
(137, 'Sans tam-tam', '999-0000000137', 1974, 'Français', 115, 1),
(138, 'Sur la route des coquillages', '999-0000000138', 1990, 'Français', 116, 1),
(139, 'Elle sera de jaspe et de corail', '999-0000000139', 1983, 'Français', 116, 1),
(140, 'L\'Amour-cent-vies', '999-0000000140', 1988, 'Français', 116, 1),
(141, 'Les Guerriers de l\'arc-en-ciel', '999-0000000141', 1985, 'Français', 117, 1),
(142, 'Kondo le requin', '999-0000000142', 1981, 'Français', 117, 9),
(143, 'Un long chemin vers la liberté', '999-0000000143', 1994, 'Français', 96, 6),
(144, 'La Pêche aux mots', '999-0000000144', 1980, 'Français', 98, 7),
(145, 'Vie et enseignement de Tierno Bokar', '999-0000000145', 1980, 'Français', 98, 6),
(146, 'Amkoullel l\'enfant Peul', '999-0000000146', 1991, 'Français', 98, 6),
(147, 'Oui mon commandant', '999-0000000147', 1994, 'Français', 98, 6),
(148, 'L\'Étrange destin de Wangrin', '999-0000000148', 1973, 'Français', 98, 1),
(149, 'La Palabre stérile', '999-0000000149', 1968, 'Français', 118, 1),
(150, 'Un piège sans fin', '999-0000000150', 1960, 'Français', 118, 1),
(151, 'Le Chant du lac', '999-0000000151', 1965, 'Français', 118, 1),
(152, 'Soleils des indépendances — Anthologie', '999-0000000152', 2000, 'Français', 63, 1),
(153, 'Poèmes africains', '999-0000000153', 2000, 'Français', 63, 8),
(154, 'Nouvelles africaines', '999-0000000154', 2000, 'Français', 63, 1),
(155, 'Clean Code', '999-0000000155', 2008, 'Français', 56, 5),
(156, 'Le Programmeur pragmatique', '999-0000000156', 1999, 'Français', 57, 5),
(157, 'Design Patterns', '999-0000000157', 1994, 'Français', 58, 5),
(158, 'Deep Learning', '999-0000000158', 2016, 'Français', 59, 5),
(159, 'Bases de données', '999-0000000159', 2010, 'Français', 60, 5),
(160, 'Texaco', '999-0000000160', 1992, 'Français', 104, 1),
(161, 'Chemin d\'école', '999-0000000161', 2010, 'Français', 104, 1),
(162, 'Solibo Magnifique', '999-0000000162', 1988, 'Français', 104, 1),
(163, 'Les Racines du ciel', '999-0000000163', 1956, 'Français', 61, 1),
(164, 'La Promesse de l\'aube', '999-0000000164', 1960, 'Français', 61, 1),
(165, 'Éducation européenne', '999-0000000165', 1945, 'Français', 61, 1),
(166, 'Le Monde s\'effondre', '999-0000000166', 1958, 'Français', 81, 1),
(167, 'La Femme de Gilles', '999-0000000167', 1937, 'Français', 62, 1),
(168, 'Mémoire de fille', '999-0000000168', 2018, 'Français', 63, 1),
(169, 'Les Années', '999-0000000169', 2008, 'Français', 63, 1),
(170, 'La Place', '999-0000000170', 1983, 'Français', 63, 1),
(171, 'Une femme', '999-0000000171', 1987, 'Français', 63, 1),
(172, 'Passion simple', '999-0000000172', 1991, 'Français', 63, 1),
(173, 'L\'Événement', '999-0000000173', 2000, 'Français', 63, 1),
(180, 'Chanson douce', '999-0000000180', 2016, 'Français', 49, 1),
(181, 'Le Pays des autres', '999-0000000181', 2020, 'Français', 49, 1),
(182, 'Dans le jardin de l\'ogre', '999-0000000182', 2014, 'Français', 49, 1),
(183, 'Une preuve d\'amour', '999-0000000183', 2017, 'Français', 49, 1),
(184, 'Petit Pays', '999-0000000184', 2016, 'Français', 50, 1),
(185, 'Jacaranda', '999-0000000185', 2010, 'Français', 50, 1),
(186, 'L\'Art de perdre', '999-0000000186', 2017, 'Français', 51, 1),
(187, 'Les Sirènes de Bagdad', '999-0000000187', 2006, 'Français', 52, 1),
(188, 'L\'Attentat', '999-0000000188', 2005, 'Français', 52, 1),
(189, 'Ce que le jour doit à la nuit', '999-0000000189', 2008, 'Français', 52, 1),
(190, 'L\'Étrange voyage de Monsieur Daldry', '999-0000000190', 2011, 'Français', 53, 1),
(191, 'Le Sang des promesses', '999-0000000191', 2012, 'Français', 52, 1),
(192, 'De nos frères blessés', '999-0000000192', 2016, 'Français', 54, 1),
(193, 'Meursault, contre-enquête', '999-0000000193', 2013, 'Français', 55, 1),
(194, 'Les Anges meurent aussi', '999-0000000194', 2010, 'Français', 55, 1),
(195, 'Le Syndrome de l\'Odyssée', '999-0000000195', 2015, 'Français', 56, 1),
(196, 'La Théorie de l\'information', '999-0000000196', 2012, 'Français', 56, 1),
(197, 'Une prière à la mer', '999-0000000197', 2018, 'Français', 52, 1),
(198, 'Les Bienveillantes', '999-0000000198', 2006, 'Français', 107, 1),
(199, 'La Vérité sur l\'affaire Harry Quebert', '999-0000000199', 2012, 'Français', 46, 1),
(200, 'Le Livre des Baltimore', '999-0000000200', 2015, 'Français', 46, 1),
(201, 'L\'Ordre du jour', '999-0000000201', 2017, 'Français', 47, 1),
(202, 'La Bataille', '999-0000000202', 1997, 'Français', 47, 1),
(203, 'Siegfried', '999-0000000203', 2003, 'Français', 47, 1),
(204, 'La Délicatesse', '999-0000000204', 2009, 'Français', 48, 1),
(205, 'Charlotte', '999-0000000205', 2014, 'Français', 48, 1),
(206, 'Vers la beauté', '999-0000000206', 2018, 'Français', 48, 1),
(207, 'Ensemble, c\'est tout', '999-0000000207', 2004, 'Français', 49, 1),
(208, 'La Consolante', '999-0000000208', 2008, 'Français', 49, 1),
(209, 'L\'Échappée belle', '999-0000000209', 2001, 'Français', 49, 1),
(210, 'L\'Oiseau bleu', '999-0000000210', 1908, 'Français', 50, 9),
(211, 'Le Grand Meaulnes', '788', 1913, 'Français', 119, 1),
(212, 'Allah n\'est pas obligé ', '999-0000000212', 2000, 'Français', 64, 1),
(213, 'Dans le café de la jeunesse', '999-0000000213', 2007, 'Français', 50, 1),
(214, 'D\'après une histoire vraie', '999-0000000214', 2015, 'Française', 48, 1),
(215, 'Hygiène de l\'assassin', '999-0000000215', 1992, 'Française', 53, 1),
(216, 'I Am Malala', '999-0000000216', 2013, 'Anglais', 43, 6),
(217, 'Autobiography of Kwamé Nkrumah', '999-000000217', 1957, 'Anglais', 120, 6),
(218, 'L\'adversaire', '999-0000000218', 2000, 'Français', 51, 1),
(219, 'L\'Afrique des grands lacs', '999-0000000219', 1998, 'Français', 64, 3),
(220, 'L\'Afrique noire est mal partie', '999-0000000220', 1962, 'Français', 67, 3),
(227, 'L\'Enfant du peuple ancien', '999-0000000227', 2010, 'Français', 92, 1),
(229, 'L\'Immoraliste', '999-0000000229', 1902, 'Français', 41, 1),
(236, 'La Horde du Contrevent', '999-0000000236', 2004, 'Français', 108, 2),
(237, 'La Liste de mes envies', '999-0000000237', 2012, 'Français', 110, 1),
(245, 'La Rue Cases-Nègres', '999-0000000245', 1950, 'Français', 93, 1),
(249, 'La Symphonie pastorale', '999-0000000249', 1919, 'Français', 41, 1),
(251, 'Le Bal des folles', '999-0000000251', 2019, 'Français', 50, 1),
(270, 'Le Silence des esprits', '999-0000000270', 1990, 'Français', 106, 1),
(272, 'Le Terroriste noir', '999-0000000272', 2012, 'Français', 109, 1),
(273, 'Le Tour du monde en 80 jours', '999-0000000273', 1872, 'Français', 36, 1),
(282, 'Les Furtifs', '978-2-37049-074-2', 2019, 'Français', 54, 1),
(283, 'Les Liaisons dangereuses', '999-0000000283', 1782, 'Français', 39, 1),
(284, 'Les Mémoires d\'Hadrien', '999-0000000284', 1951, 'Français', 37, 1),
(285, 'Djaïli', '9782490155255', 2020, 'Français', 108, 1),
(286, 'L\'île mystérieuse', '999-0000000286', 1875, 'Français', 36, 1),
(287, 'Moderato Cantabile', '999-0000000287', 1958, 'Français', 38, 1),
(288, 'Où on va papa', '9782234061170', 2008, 'Français', 55, 1),
(289, 'Pluie et vent sur Télumée Miracle', '9782020239257', 1972, 'Français', 106, 1),
(290, 'Rwanda: le génocide', '9782910019501', 1999, 'Français', 122, 3),
(291, 'Steve Jobs', '9781451648539', 2011, 'Anglais', 44, 6),
(292, 'Stupeur et Tremblements', '2-226-10950-1 (ISBN-', 1999, 'Français', 53, 6),
(293, 'Thérèse Desqueyroux', '999-0000000293', 1927, 'Français', 42, 1),
(294, 'Un dimanche à la piscine à Kigali', '9782070329519', 2000, 'Français', 110, 3),
(296, 'Vingt Mille Lieues sous les mers', '999-0000000296', 1869, 'Français', 36, 2),
(297, 'Sublime Sacrifice', '978-2-916532-18-9', 2010, 'Français', 123, 7),
(298, 'Destin de Clandestin', '978-2-916532-83-7', 2018, 'Français', 143, 1),
(299, 'Sous le pouvoir des Blakoros 1', '978-2723605564', 1980, 'Français', 144, 10),
(300, 'Sous le pouvoir des Blakoros 2', '978-2-7236-0556-4', 1982, 'Français', 144, 1),
(301, 'Charles Quint: l\'Empire éphémère', '9782228893145', 2000, 'Français', 145, 3),
(302, 'Les Guerres de Gaules', '978-0-201-89684-8', 1969, 'Français', 146, 6),
(303, 'The Art of Computer Programming', '978-0-201-89683-1', 1968, 'Anglais', 147, 5),
(304, 'Cracking the Coding Interview : 189 Programming Questions and Solutions', '9780984782857', 2015, 'Anglais', 148, 5),
(305, 'Les Misérables', '978-2070409748', 1862, 'Français', 2, 1),
(306, 'Germinal', '978-2070402282', 1885, 'Français', 6, 1);

-- --------------------------------------------------------

--
-- Structure de la table `penalite`
--

DROP TABLE IF EXISTS `penalite`;
CREATE TABLE IF NOT EXISTS `penalite` (
  `Id_Penalite` int NOT NULL AUTO_INCREMENT,
  `Montant_Penalite` int NOT NULL DEFAULT '0',
  `Motif_Penalite` varchar(100) NOT NULL,
  `Statut_Penalite` varchar(20) DEFAULT 'Non payee',
  `Id_Emprunt` int NOT NULL,
  PRIMARY KEY (`Id_Penalite`),
  UNIQUE KEY `Id_Emprunt` (`Id_Emprunt`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- --------------------------------------------------------

--
-- Structure de la table `reservation`
--

DROP TABLE IF EXISTS `reservation`;
CREATE TABLE IF NOT EXISTS `reservation` (
  `Id_Reservation` int NOT NULL AUTO_INCREMENT,
  `Date_Reservation` datetime NOT NULL,
  `Limite_Reservation` datetime NOT NULL,
  `Statut_Reservation` varchar(20) DEFAULT 'En attente',
  `Id_Utilisateur` int NOT NULL,
  `Id_Exemplaire` int NOT NULL,
  PRIMARY KEY (`Id_Reservation`),
  KEY `Id_Exemplaire` (`Id_Exemplaire`),
  KEY `reservation_ibfk_1` (`Id_Utilisateur`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `reservation`
--

INSERT INTO `reservation` (`Id_Reservation`, `Date_Reservation`, `Limite_Reservation`, `Statut_Reservation`, `Id_Utilisateur`, `Id_Exemplaire`) VALUES
(7, '2026-06-30 01:24:05', '2026-07-01 00:00:00', 'En attente', 2, 130),
(8, '2026-06-30 01:38:24', '2026-07-02 00:00:00', 'En attente', 3, 55),
(9, '2026-06-30 13:55:37', '2026-07-01 00:00:00', 'En attente', 4, 142);

-- --------------------------------------------------------

--
-- Structure de la table `utilisateur`
--

DROP TABLE IF EXISTS `utilisateur`;
CREATE TABLE IF NOT EXISTS `utilisateur` (
  `Id_Utilisateur` int NOT NULL AUTO_INCREMENT,
  `Nom_Utilisateur` varchar(50) NOT NULL,
  `Prenom_Utilisateur` varchar(50) NOT NULL,
  `Email_Utilisateur` varchar(100) NOT NULL,
  `Motdepasse_Utilisateur` varchar(255) NOT NULL,
  `Telephone_Utilisateur` varchar(20) DEFAULT NULL,
  `DateInscription_Utilisateur` date NOT NULL,
  `Role_Utilisateur` enum('admin','utilisateur') DEFAULT NULL,
  PRIMARY KEY (`Id_Utilisateur`),
  UNIQUE KEY `Email_Utilisateur` (`Email_Utilisateur`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `utilisateur`
--

INSERT INTO `utilisateur` (`Id_Utilisateur`, `Nom_Utilisateur`, `Prenom_Utilisateur`, `Email_Utilisateur`, `Motdepasse_Utilisateur`, `Telephone_Utilisateur`, `DateInscription_Utilisateur`, `Role_Utilisateur`) VALUES
(2, 'KACOU', 'Jean Ferez', 'ferrezkacou@gmail.com', '$2y$10$t7u.YIys93ZI2qr2ao1TleC5DEFJIKuCHstOSLLMHzhyrH/xZkMtu', '0161490743', '2026-06-30', 'utilisateur'),
(3, 'KACOU', 'Emmanuel Arrol', 'arrolemmanuel@gmail.com', '$2y$10$.bvaE/aE424HT5Ce9OUWvOFX3s/UFL1Heza/G8J5RHCCqu.mQM/qm', '0566105532', '2026-06-30', 'utilisateur'),
(4, 'KACOU', 'Jean Ferez', 'jeanferez@gmail.com', '$2y$10$fIZ0F3Kw6N5vwDJ1V9ixJ..axqdm05aiO2/swS/7NpdEvAsTZvw1S', '0161490743', '2026-06-30', 'utilisateur'),
(5, 'Admin', 'BiblioTec', 'admin@bibliotec.local', '$2y$10$nhCsvtD9fLhkF9a1P2kK4.nG7aFA2gSYFaV1ZczIYLfkgSFRvwuXu', NULL, '0000-00-00', 'admin');

--
-- Contraintes pour les tables déchargées
--

--
-- Contraintes pour la table `emprunt`
--
ALTER TABLE `emprunt`
  ADD CONSTRAINT `emprunt_ibfk_2` FOREIGN KEY (`Id_Exemplaire`) REFERENCES `exemplaire` (`Id_Exemplaire`);

--
-- Contraintes pour la table `exemplaire`
--
ALTER TABLE `exemplaire`
  ADD CONSTRAINT `exemplaire_ibfk_1` FOREIGN KEY (`Id_Livre`) REFERENCES `livre` (`Id_Livre`);

--
-- Contraintes pour la table `livre`
--
ALTER TABLE `livre`
  ADD CONSTRAINT `livre_ibfk_1` FOREIGN KEY (`Id_Auteur`) REFERENCES `auteur` (`Id_Auteur`) ON DELETE RESTRICT ON UPDATE CASCADE,
  ADD CONSTRAINT `livre_ibfk_2` FOREIGN KEY (`Id_Categorie`) REFERENCES `categorie` (`Id_Categorie`) ON DELETE RESTRICT ON UPDATE CASCADE;

--
-- Contraintes pour la table `penalite`
--
ALTER TABLE `penalite`
  ADD CONSTRAINT `penalite_ibfk_1` FOREIGN KEY (`Id_Emprunt`) REFERENCES `emprunt` (`Id_Emprunt`) ON DELETE CASCADE;

--
-- Contraintes pour la table `reservation`
--
ALTER TABLE `reservation`
  ADD CONSTRAINT `reservation_ibfk_1` FOREIGN KEY (`Id_Utilisateur`) REFERENCES `utilisateur` (`Id_Utilisateur`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
