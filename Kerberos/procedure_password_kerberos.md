Faire d’abord un test/simulation pour vérifier notamment la réplication AD. Le script prévoit des modes de simulation sans modification du mot de passe.
Vérifier que tous les DC sont joignables et que la réplication AD est saine.
Effectuer le 1er reset réel du compte krbtgt (mode 6 pour le compte PROD/REAL).
Vérifier que le nouveau pwdLastSet s'est bien répliqué sur tous les RWDC.
Attendre au minimum la durée de vie maximale des tickets Kerberos, soit 10 h par défaut dans le script.
Effectuer le 2e reset réel de krbtgt.
Vérifier à nouveau la réplication sur tous les DC et surveiller les éventuelles erreurs d'authentification Kerberos.
