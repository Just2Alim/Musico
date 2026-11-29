(() => {
  let music;

  const song = (item) => ({
    id: item.id,
    title: item.attributes?.name ?? '',
    artist: item.attributes?.artistName ?? '',
    album: item.attributes?.albumName ?? '',
    artworkUrl: item.attributes?.artwork?.url
      ?.replace('{w}', '400').replace('{h}', '400') ?? '',
    durationMillis: item.attributes?.durationInMillis ?? 0,
  });

  let configuration;
  let tokenRequest;
  window.musicoConfigureAppleMusic = (url, key) => {
    if (!configuration) configuration = { url, key };
    if (configuration.url !== url || configuration.key !== key) {
      throw new Error('Apple Music configuration cannot be changed after initialization.');
    }
    if (!tokenRequest) {
      tokenRequest = fetch(`${url}/functions/v1/music-kit-token`, {
        headers: { apikey: key },
      }).then(async (response) => {
        if (!response.ok) {
          const detail = await response.json().catch(() => ({}));
          throw new Error(detail.error ?? `Apple Music setup failed (${response.status}).`);
        }
        return response.json();
      }).then(({ token }) => {
        if (!token) throw new Error('Apple Music token service returned no token.');
        const instance = window.MusicKit.configure({
          developerToken: token,
          app: { name: 'Musico', build: '1.0.0' },
        });
        music = instance;
        return instance;
      }).catch((error) => {
        tokenRequest = undefined;
        throw error;
      });
    }
    return tokenRequest;
  };

  window.musicoAppleMusic = async (method, args) => {
    if (!configuration) throw new Error('Apple Music configuration is missing.');
    switch (method) {
      case 'authorize': {
        const playerPromise = tokenRequest;
        if (!playerPromise) throw new Error('Apple Music setup was not started.');
        const player = await playerPromise;
        return Boolean(await player.authorize());
      }
      case 'search': {
        const player = await tokenRequest;
        if (!player.isAuthorized) throw new Error('Authorize Apple Music first.');
        const result = await player.api.music('v1/catalog', player.storefrontId, 'search', {
          term: args[0], types: 'songs', limit: 25,
        });
        return (result.data?.results?.songs?.data ?? []).map(song);
      }
      case 'play': {
        const player = await tokenRequest;
        await player.setQueue({ songs: [args[0]] });
        await player.play();
        return;
      }
      case 'pause': await (await tokenRequest).pause(); return;
      case 'resume': await (await tokenRequest).play(); return;
      case 'next': await (await tokenRequest).skipToNextItem(); return;
      case 'previous': await (await tokenRequest).skipToPreviousItem(); return;
      default: throw new Error('Unsupported Apple Music command.');
    }
  };
})();
