const { withInfoPlist } = require('expo/config-plugins');

/** expo-task-manager déclare aussi le mode « fetch », que l'appli n'utilise pas : Apple demanderait pourquoi. */
module.exports = (config) =>
  withInfoPlist(config, (c) => {
    c.modResults.UIBackgroundModes = (c.modResults.UIBackgroundModes ?? []).filter((m) => m !== 'fetch');
    return c;
  });
