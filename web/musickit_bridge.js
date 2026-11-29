(() => {
  let music;
  let ready;
  const initialize = () => {
    if (ready) return ready;
    ready = new Promise((resolve, reject) => {
      const configure = async () => {
        try {
          const url = document.querySelector('meta[name="musico-supabase-url"]')?.content;
          const key = document.querySelector('meta[name="musico-supabase-anon-key"]')?.content;
          if (!url || !key || url.includes('%SUPABASE_')) {
            throw new Error('Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY for the web build.');
          }
          const response = await fetch(`${url}/functions/v1/music-kit-token`, {
            headers: { apikey: key },
          });
          if (!response.ok) throw new Error(`Token service: ${response.status}`);
          const { token } = await response.json();
          music = await window.MusicKit.configure({
            developerToken: token,
            app: { name: 'Musico', build: '1.0.0' },
          });
          resolve(music);
        } catch (error) {
          ready = undefined;
          reject(error);
        }
      };
      if (window.MusicKit) configure();
      else document.addEventListener('musickitloaded', configure, { once: true });
    });
    return ready;
  };

  const song = (item) => ({
    id: item.id,
    title: item.attributes?.name ?? '',
    artist: item.attributes?.artistName ?? '',
    album: item.attributes?.albumName ?? '',
    artworkUrl: item.attributes?.artwork?.url
      ?.replace('{w}', '400').replace('{h}', '400') ?? '',
    durationMillis: item.attributes?.durationInMillis ?? 0,
  });

  window.musicoAppleMusic = async (method, args) => {
    const player = await initialize();
    switch (method) {
      case 'authorize':
        return Boolean(await player.authorize());
      case 'search': {
        if (!player.isAuthorized) throw new Error('Authorize Apple Music first.');
        const result = await player.api.music('v1/catalog', player.storefrontId, 'search', {
          term: args[0], types: 'songs', limit: 25,
        });
        return (result.data?.results?.songs?.data ?? []).map(song);
      }
      case 'play':
        await player.setQueue({ songs: [args[0]] });
        await player.play();
        return;
      case 'pause': await player.pause(); return;
      case 'resume': await player.play(); return;
      case 'next': await player.skipToNextItem(); return;
      case 'previous': await player.skipToPreviousItem(); return;
      default: throw new Error('Unsupported Apple Music command.');
    }
  };
})();
