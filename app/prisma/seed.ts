import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  console.log('🌱 Début du seed...');

  // =============================================
  // 1. PAYS
  // =============================================
  const pays = [
    { id: 1, code: 'FR', nom: 'France', codeISO: 'FRA' },
    { id: 2, code: 'BE', nom: 'Belgique', codeISO: 'BEL' },
    { id: 3, code: 'CH', nom: 'Suisse', codeISO: 'CHE' },
    { id: 4, code: 'DE', nom: 'Allemagne', codeISO: 'DEU' },
    { id: 5, code: 'ES', nom: 'Espagne', codeISO: 'ESP' },
    { id: 6, code: 'IT', nom: 'Italie', codeISO: 'ITA' },
    { id: 7, code: 'GB', nom: 'Royaume-Uni', codeISO: 'GBR' },
  ];

  for (const p of pays) {
    await prisma.pays.upsert({
      where: { id: p.id },
      update: {},
      create: p,
    });
  }

  // =============================================
  // 2. AÉRODROMES
  // =============================================
  const aerodromes = [
    {
      id: 1,
      codeOACI: 'LFRI',
      nom: 'Aérodrome de Vannes - Golfe du Morbihan',
      ville: 'Vannes',
      paysId: 1,
      latitude: 47.7244,
      longitude: -2.7506,
      altitude: 131,
      typeAerodrome: 'Aérodrome',
      indicatifOACI: 'LFRI',
    },
    {
      id: 2,
      codeOACI: 'LFRS',
      nom: 'Aéroport de Nantes Atlantique',
      ville: 'Nantes',
      paysId: 1,
      latitude: 47.1581,
      longitude: -1.5528,
      altitude: 27,
      typeAerodrome: 'Aéroport',
      indicatifOACI: 'LFRS',
    },
    {
      id: 3,
      codeOACI: 'LFLL',
      nom: 'Aéroport de Lyon-Saint Exupéry',
      ville: 'Lyon',
      paysId: 1,
      latitude: 45.7264,
      longitude: 5.0909,
      altitude: 250,
      typeAerodrome: 'Aéroport',
      indicatifOACI: 'LFLL',
    },
    // ... (autres aérodromes)
  ];

  for (const a of aerodromes) {
    await prisma.aerodrome.upsert({
      where: { id: a.id },
      update: {},
      create: a,
    });
  }

  // =============================================
  // 3. CATÉGORIES DE PROPULSION
  // =============================================
  const categoriesPropulsion = [
    { id: 1, nom: 'Avion à hélice', description: 'Moteur à hélice' },
    { id: 2, nom: 'Avion à réaction', description: 'Moteur à réaction' },
    { id: 3, nom: 'Hélicoptère', description: 'Rotor principal' },
    { id: 4, nom: 'ULM', description: 'Ultra Léger Motorisé' },
    { id: 5, nom: 'Drone', description: 'Aéronef sans pilote' },
  ];

  for (const cp of categoriesPropulsion) {
    await prisma.categoriePropulsion.upsert({
      where: { id: cp.id },
      update: {},
      create: cp,
    });
  }

  // =============================================
  // 4. MODÈLES D'AÉRONEFS
  // =============================================
  const modelesAeronefs = [
    {
      id: 1,
      nom: 'Cessna 172 Skyhawk',
      constructeur: 'Cessna',
      categoriePropulsionId: 1,
      mtoW: 1159,
      nombrePlaces: 4,
      autonomie: 8,
      vitesseCroisière: 226,
    },
    {
      id: 2,
      nom: 'Piper PA-28 Cherokee',
      constructeur: 'Piper',
      categoriePropulsionId: 1,
      mtoW: 1150,
      nombrePlaces: 4,
      autonomie: 7,
      vitesseCroisière: 200,
    },
    {
      id: 3,
      nom: 'Robin DR400',
      constructeur: 'Avions Robin',
      categoriePropulsionId: 1,
      mtoW: 1150,
      nombrePlaces: 4,
      autonomie: 8,
      vitesseCroisière: 230,
    },
    // ... (autres modèles)
  ];

  for (const ma of modelesAeronefs) {
    await prisma.modeleAeronef.upsert({
      where: { id: ma.id },
      update: {},
      create: ma,
    });
  }

  // =============================================
  // 5. EXPLOITANTS
  // =============================================
  const typesExploitant = [
    { id: 1, nom: 'Club aéronautique', description: 'Club de vol' },
    { id: 2, nom: 'École de pilotage', description: 'École de formation' },
    { id: 3, nom: 'Compagnie aérienne', description: 'Compagnie commerciale' },
    { id: 4, nom: 'Particulier', description: 'Propriétaire privé' },
  ];

  for (const te of typesExploitant) {
    await prisma.typeExploitant.upsert({
      where: { id: te.id },
      update: {},
      create: te,
    });
  }

  const exploitants = [
    {
      id: 1,
      nom: 'Aéroclub de Vannes',
      typeExploitantId: 1,
      adresse: 'Aérodrome de Vannes, 56000 Vannes',
      codeOACI: 'LFRI',
      telephone: '02 97 46 00 00',
      email: 'contact@aeroclub-vannes.fr',
      paysId: 1,
    },
    {
      id: 2,
      nom: 'École de Pilotage Atlantique',
      typeExploitantId: 2,
      adresse: 'Aéroport de Nantes, 44000 Nantes',
      codeOACI: 'LFRS',
      telephone: '02 40 12 34 56',
      email: 'contact@ecole-pilotage.fr',
      paysId: 1,
    },
    // ... (autres exploitants)
  ];

  for (const e of exploitants) {
    await prisma.exploitant.upsert({
      where: { id: e.id },
      update: {},
      create: e,
    });
  }

  // =============================================
  // 6. AÉRONEFS
  // =============================================
  const aeronefs = [
    {
      id: 1,
      immatriculation: 'F-GABC',
      modeleId: 1,
      exploitantId: 1,
      anneeConstruction: 2015,
      heureVol: 1500,
      statut: 'Actif',
      adresseModeS: '406B1D',
    },
    {
      id: 2,
      immatriculation: 'F-GDEF',
      modeleId: 2,
      exploitantId: 1,
      anneeConstruction: 2018,
      heureVol: 800,
      statut: 'Actif',
      adresseModeS: '406B2A',
    },
    // ... (autres aéronefs)
  ];

  for (const a of aeronefs) {
    await prisma.aeronef.upsert({
      where: { id: a.id },
      update: {},
      create: a,
    });
  }

  // =============================================
  // 7. TYPES DE VOYAGE DGAC
  // =============================================
  const typesVoyageDGAC = [
    { id: 1, code: 'VFR', nom: 'Vol à vue', description: 'Vol selon les règles VFR' },
    { id: 2, code: 'IFR', nom: 'Vol aux instruments', description: 'Vol selon les règles IFR' },
    { id: 3, code: 'LOC', nom: 'Vol local', description: 'Vol dans un rayon de 30 km' },
    { id: 4, code: 'NAV', nom: 'Vol de navigation', description: 'Vol de navigation longue distance' },
  ];

  for (const tv of typesVoyageDGAC) {
    await prisma.typeVoyageDGAC.upsert({
      where: { id: tv.id },
      update: {},
      create: tv,
    });
  }

  // =============================================
  // 8. TYPES DE MOUVEMENT
  // =============================================
  const typesMouvement = [
    { id: 1, nom: 'Décollage', description: 'Décollage' },
    { id: 2, nom: 'Atterrissage', description: 'Atterrissage' },
    { id: 3, nom: 'Survol', description: 'Survol sans atterrissage' },
  ];

  for (const tm of typesMouvement) {
    await prisma.typeMouvement.upsert({
      where: { id: tm.id },
      update: {},
      create: tm,
    });
  }

  // =============================================
  // 9. INDICATIFS OACI
  // =============================================
  const indicatifsOACI = [
    { id: 1, code: 'ATC', description: 'Contrôle aérien' },
    { id: 2, code: 'GND', description: 'Sol' },
    { id: 3, code: 'TWR', description: 'Tour' },
    { id: 4, nom: 'APP', description: 'Approche' },
  ];

  for (const io of indicatifsOACI) {
    await prisma.indicatifOACI.upsert({
      where: { id: io.id },
      update: {},
      create: io,
    });
  }

  // =============================================
  // 10. DOSSIERS DE VOL (exemples)
  // =============================================
  const dossiersVol = [
    {
      id: 1,
      numero: 'DV-2026-0001',
      dateCreation: new Date('2026-01-15'),
      aerodromeId: 1,
      exploitantId: 1,
      typeVoyageId: 1,
      statut: 'Validé',
    },
    {
      id: 2,
      numero: 'DV-2026-0002',
      dateCreation: new Date('2026-01-20'),
      aerodromeId: 2,
      exploitantId: 2,
      typeVoyageId: 2,
      statut: 'Brouillon',
    },
  ];

  for (const dv of dossiersVol) {
    await prisma.dossierVol.upsert({
      where: { id: dv.id },
      update: {},
      create: dv,
    });
  }

  // =============================================
  // 11. MOUVEMENTS (exemples)
  // =============================================
  const mouvements = [
    {
      id: 1,
      dossierVolId: 1,
      aeronefId: 1,
      typeMouvementId: 1,
      dateHeure: new Date('2026-01-15T09:00:00Z'),
      type: 'Décollage',
      dureeVol: 60,
      pilote: 'Jean Dupont',
    },
    {
      id: 2,
      dossierVolId: 1,
      aeronefId: 1,
      typeMouvementId: 2,
      dateHeure: new Date('2026-01-15T10:00:00Z'),
      type: 'Atterrissage',
      dureeVol: 60,
      pilote: 'Jean Dupont',
    },
  ];

  for (const m of mouvements) {
    await prisma.mouvement.upsert({
      where: { id: m.id },
      update: {},
      create: m,
    });
  }

  // =============================================
  // 12. CLIENTS
  // =============================================
  const clients = [
    {
      id: 1,
      nom: 'Aéro Services',
      type: 'Entreprise',
      adresse: '1 Rue de l\'Aviation, 56000 Vannes',
      codePostal: '56000',
      ville: 'Vannes',
      paysId: 1,
      telephone: '02 97 00 00 00',
      email: 'contact@aero-services.fr',
      siret: '12345678901234',
    },
    {
      id: 2,
      nom: 'Jean Martin',
      type: 'Particulier',
      adresse: '2 Rue des Pilotes, 44000 Nantes',
      codePostal: '44000',
      ville: 'Nantes',
      paysId: 1,
      telephone: '06 00 00 00 00',
      email: 'jean.martin@example.com',
    },
  ];

  for (const c of clients) {
    await prisma.client.upsert({
      where: { id: c.id },
      update: {},
      create: c,
    });
  }

  // =============================================
  // 13. PLAN COMPTABLE
  // =============================================
  const planComptable = [
    { id: 1, code: '706', libelle: 'Prestations de services', type: 'Produit' },
    { id: 2, code: '708', libelle: 'Produits divers', type: 'Produit' },
    { id: 3, code: '606', libelle: 'Achats de marchandises', type: 'Charge' },
    { id: 4, code: '622', libelle: 'Rémunérations du personnel', type: 'Charge' },
    { id: 5, code: '512', libelle: 'Banque', type: 'Actif' },
  ];

  for (const pc of planComptable) {
    await prisma.planComptable.upsert({
      where: { id: pc.id },
      update: {},
      create: pc,
    });
  }

  // =============================================
  // 14. RUBRIQUES DE FACTURATION
  // =============================================
  const rubriquesFacturation = [
    {
      id: 1,
      code: 'LAND',
      libelle: 'Taxes d\'atterrissage',
      description: 'Taxes pour atterrissage',
      montant: 50.0,
      type: 'Variable',
      planComptableId: 1,
    },
    {
      id: 2,
      code: 'PARK',
      libelle: 'Taxes de stationnement',
      description: 'Taxes pour stationnement',
      montant: 20.0,
      type: 'Heure',
      planComptableId: 1,
    },
    {
      id: 3,
      code: 'FUEL',
      libelle: 'Carburant',
      description: 'Vente de carburant',
      montant: 2.5,
      type: 'Variable',
      planComptableId: 1,
    },
  ];

  for (const rf of rubriquesFacturation) {
    await prisma.rubriqueFacturation.upsert({
      where: { id: rf.id },
      update: {},
      create: rf,
    });
  }

  // =============================================
  // 15. RÔLES ET PERMISSIONS
  // =============================================
  const permissions = [
    { id: 1, nom: 'Gérer les utilisateurs', description: 'Créer, modifier, supprimer des utilisateurs' },
    { id: 2, nom: 'Gérer les aéronefs', description: 'Créer, modifier, supprimer des aéronefs' },
    { id: 3, nom: 'Gérer les vols', description: 'Créer, modifier, supprimer des dossiers de vol' },
    { id: 4, nom: 'Gérer la facturation', description: 'Créer, modifier, supprimer des factures' },
    { id: 5, nom: 'Voir les rapports', description: 'Accès aux rapports et statistiques' },
  ];

  for (const p of permissions) {
    await prisma.permission.upsert({
      where: { id: p.id },
      update: {},
      create: p,
    });
  }

  const roles = [
    { id: 1, nom: 'Administrateur', description: 'Accès complet à toutes les fonctionnalités' },
    { id: 2, nom: 'Gestionnaire', description: 'Gestion des vols et des aéronefs' },
    { id: 3, nom: 'Comptable', description: 'Gestion de la facturation et de la comptabilité' },
    { id: 4, nom: 'Pilote', description: 'Accès limité aux informations de vol' },
  ];

  for (const r of roles) {
    await prisma.role.upsert({
      where: { id: r.id },
      update: {},
      create: r,
    });
  }

  // Associer les permissions aux rôles
  const rolePermissions = [
    // Administrateur : toutes les permissions
    { roleId: 1, permissionId: 1 },
    { roleId: 1, permissionId: 2 },
    { roleId: 1, permissionId: 3 },
    { roleId: 1, permissionId: 4 },
    { roleId: 1, permissionId: 5 },
    // Gestionnaire : gestion des utilisateurs, aéronefs, vols
    { roleId: 2, permissionId: 1 },
    { roleId: 2, permissionId: 2 },
    { roleId: 2, permissionId: 3 },
    // Comptable : gestion de la facturation
    { roleId: 3, permissionId: 4 },
    // Pilote : voir les rapports
    { roleId: 4, permissionId: 5 },
  ];

  for (const rp of rolePermissions) {
    await prisma.rolePermission.upsert({
      where: { roleId_permissionId: { roleId: rp.roleId, permissionId: rp.permissionId } },
      update: {},
      create: rp,
    });
  }

  // =============================================
  // 16. UTILISATEURS (avec mots de passe hashés)
  // =============================================
  const users = [
    {
      email: 'admin@aerogest.local',
      motDePasse: await bcrypt.hash('admin123', 10),
      nom: 'Admin',
      prenom: 'AeroGest',
      roleId: 1, // Administrateur
      aerodromeId: 1, // LFRI
    },
    {
      email: 'gestionnaire@aerogest.local',
      motDePasse: await bcrypt.hash('gestionnaire123', 10),
      nom: 'Gestionnaire',
      prenom: 'AeroGest',
      roleId: 2, // Gestionnaire
      aerodromeId: 1,
    },
    {
      email: 'comptable@aerogest.local',
      motDePasse: await bcrypt.hash('comptable123', 10),
      nom: 'Comptable',
      prenom: 'AeroGest',
      roleId: 3, // Comptable
      aerodromeId: 1,
    },
  ];

  for (const u of users) {
    await prisma.utilisateur.upsert({
      where: { email: u.email },
      update: {},
      create: u,
    });
  }

  console.log('✅ Seed terminé avec succès !');
}

main()
  .catch((e) => {
    console.error('❌ Erreur pendant le seed :', e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
