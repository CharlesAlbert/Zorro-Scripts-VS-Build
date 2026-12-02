#pragma once
// =====================================================================================================================
//  CA-Zorro — Codes brokerCommand (table de correspondance nom <-> code)
// ---------------------------------------------------------------------------------------------------------------------
//  Toutes les fonctionnalités propres à CA-Bourse sont offertes par des codes personnalisés passés à la fonction
//  standard Zorro `BrokerCommand(int Command, intptr_t Parameter)`. Un script les appelle via `brokerCommand(code, p)`.
//
//  Zorro réserve les plages UTILISATEUR au-delà de ses propres codes (< 2000) :
//    - 2000..2999 : commandes à paramètre NUMÉRIQUE
//    - 4000..5999 : commandes à paramètre TEXTE (ou numérique selon la commande)
//
//  Référence détaillée (paramètre, valeur de retour, exemples, traces) : docs/REFERENCE_BROKERCOMMAND.md
//  Les codes STANDARD de Zorro traités par le pilote (SET_HWND 172, GET_POSITION 53, DO_CANCEL 301,
//  SET_ORDERTYPE 157, SET_WAIT 170, GET_WAIT 42) gardent leurs noms Zorro et ne sont pas redéfinis ici.
// =====================================================================================================================

// ---- Comptes & soldes -----------------------------------------------------------------------------------------------
#define CA_Bourse_Comptes                      4030  // Choisit le compte des ordres suivants ("PEA_CA"; "" = principal)
#define CA_Bourse_ActifAutorise                4031  // L'actif est-il autorisé sur le compte des ordres (liste CSV) ?
#define CA_Bourse_Liquidites                   4001  // Liquidités d'un compte nommé, ex. brokerCommand(4001,"PEA")
#define CA_Bourse_Valorisation                 4002  // Valorisation totale d'un compte nommé

// ---- Ordres (à blanc / réels / état) --------------------------------------------------------------------------------
#define CA_Bourse_OrdreABlanc                  4020  // Ordre À BLANC "actif,A|V,qté,limite[,CPT|SRD]" (jamais /place)
#define CA_Bourse_OrdreReel                    4021  // Ordre RÉEL (même texte, limite obligatoire). Exige AllowOrderPlacement=1
#define CA_Bourse_EtatOrdre                    4022  // État d'un ordre relu à la banque (CAOrderState ; -1 inconnu)
#define CA_Bourse_EtatOrdreLocal               2003  // État LOCAL (CAOrderState) de l'ordre Zorro n° Parameter
#define CA_Bourse_OrdresEnAttente              2001  // Les ordres en attente sont-ils lisibles ? (1/0)
#define CA_Bourse_MouvementsDuJour             2002  // Les mouvements du jour sont-ils lisibles ? (1/0)

// ---- Négociabilité & éligibilité d'un instrument --------------------------------------------------------------------
#define CA_Bourse_Negociable                   4010  // L'ISIN est-il négociable (dispatch joignable) ? (1/0)
#define CA_Bourse_Eligibilite                  4040  // Éligibilité ISIN sur le compte (ordersetup seul) : 0/1/3 (3 = SRD)
#define CA_Bourse_EligibilitePlace             4042  // Comme 4040 avec code de place : "ISIN,CODE"
#define CA_Bourse_ReleveDispatch               4041  // RELEVÉ (lecture seule) de la réponse dispatch d'un ISIN

// ---- Règlement & modes d'ordre --------------------------------------------------------------------------------------
#define CA_Bourse_Reglement                    4032  // Règlement imposé aux ordres suivants ("CPT"/"SRD"/"" = règle compte)
#define CA_Bourse_ArretUrgence                 4033  // Arrêt d'urgence décidé par le script (1 actif / 0 levé)
#define CA_Bourse_DureeGTC                     4034  // Durée de vie (s) des GTC non exécutés (0 = illimité, -1 = DureeGTCSec)
#define CA_Bourse_ClotureGTC                   4035  // 1 = clôtures laissées en carnet (suivies par BrokerTrade)

// ---- Listes & catalogue Euronext ------------------------------------------------------------------------------------
#define CA_Bourse_VerifieActifListe            4050  // Vérifie un actif de liste "ISIN,NOM" (IT-Finance). Cours / -1 / -2 / 0
#define CA_Bourse_EcritCatalogue               4051  // Écrit le catalogue Euronext vérifié (texte = chemin ; "+" = complète)

// ---- SRD, tarifs, pas de cotation -----------------------------------------------------------------------------------
#define CA_Bourse_SRDSeancesAvantLiquidation   4060  // Séances avant la prochaine liquidation SRD (0 = le jour même)
#define CA_Bourse_SRDDateLiquidation           4061  // Date de la prochaine liquidation SRD (AAAAMMJJ)
#define CA_Bourse_Commission                   4062  // Variable Commission de Zorro pour un ordre de Parameter EUR
#define CA_Bourse_PasDeCotation                4063  // Pas de cotation (tickSize) de l'actif en paramètre (0 si inconnu)

// ---- Diagnostics (source de données graphique CA-Bourse) ------------------------------------------------------------
#define CA_Bourse_DiagSessionGraphique         4070  // Diag : tente la session graphique /charts pour un ISIN (1/0)
#define CA_Bourse_DiagHandshake                4071  // Diag : handshake complet init/markets/stock pour un ISIN (1/0)
