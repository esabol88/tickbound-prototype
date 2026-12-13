
var Module;

if (typeof Module === 'undefined') Module = eval('(function() { try { return Module || {} } catch(e) { return {} } })()');

if (!Module.expectedDataFileDownloads) {
  Module.expectedDataFileDownloads = 0;
  Module.finishedDataFileDownloads = 0;
}
Module.expectedDataFileDownloads++;
(function() {
 var loadPackage = function(metadata) {

  var PACKAGE_PATH;
  if (typeof window === 'object') {
    PACKAGE_PATH = window['encodeURIComponent'](window.location.pathname.toString().substring(0, window.location.pathname.toString().lastIndexOf('/')) + '/');
  } else if (typeof location !== 'undefined') {
      // worker
      PACKAGE_PATH = encodeURIComponent(location.pathname.toString().substring(0, location.pathname.toString().lastIndexOf('/')) + '/');
    } else {
      throw 'using preloaded data can only be done on a web page or in a web worker';
    }
    var PACKAGE_NAME = 'game.data';
    var REMOTE_PACKAGE_BASE = 'game.data';
    if (typeof Module['locateFilePackage'] === 'function' && !Module['locateFile']) {
      Module['locateFile'] = Module['locateFilePackage'];
      Module.printErr('warning: you defined Module.locateFilePackage, that has been renamed to Module.locateFile (using your locateFilePackage for now)');
    }
    var REMOTE_PACKAGE_NAME = typeof Module['locateFile'] === 'function' ?
    Module['locateFile'](REMOTE_PACKAGE_BASE) :
    ((Module['filePackagePrefixURL'] || '') + REMOTE_PACKAGE_BASE);

    var REMOTE_PACKAGE_SIZE = metadata.remote_package_size;
    var PACKAGE_UUID = metadata.package_uuid;

    function fetchRemotePackage(packageName, packageSize, callback, errback) {
      if (window.SCYLD_DATA) { var b = atob(window.SCYLD_DATA), u = new Uint8Array(b.length); for (var i = 0; i < b.length; i++) u[i] = b.charCodeAt(i); window.SCYLD_DATA = null; callback(u.buffer); return; }
      var xhr = new XMLHttpRequest();
      xhr.open('GET', packageName, true);
      xhr.responseType = 'arraybuffer';
      xhr.onprogress = function(event) {
        var url = packageName;
        var size = packageSize;
        if (event.total) size = event.total;
        if (event.loaded) {
          if (!xhr.addedTotal) {
            xhr.addedTotal = true;
            if (!Module.dataFileDownloads) Module.dataFileDownloads = {};
            Module.dataFileDownloads[url] = {
              loaded: event.loaded,
              total: size
            };
          } else {
            Module.dataFileDownloads[url].loaded = event.loaded;
          }
          var total = 0;
          var loaded = 0;
          var num = 0;
          for (var download in Module.dataFileDownloads) {
            var data = Module.dataFileDownloads[download];
            total += data.total;
            loaded += data.loaded;
            num++;
          }
          total = Math.ceil(total * Module.expectedDataFileDownloads/num);
          if (Module['setStatus']) Module['setStatus']('Downloading data... (' + loaded + '/' + total + ')');
        } else if (!Module.dataFileDownloads) {
          if (Module['setStatus']) Module['setStatus']('Downloading data...');
        }
      };
      xhr.onerror = function(event) {
        throw new Error("NetworkError for: " + packageName);
      }
      xhr.onload = function(event) {
        if (xhr.status == 200 || xhr.status == 304 || xhr.status == 206 || (xhr.status == 0 && xhr.response)) { // file URLs can return 0
          var packageData = xhr.response;
          callback(packageData);
        } else {
          throw new Error(xhr.statusText + " : " + xhr.responseURL);
        }
      };
      xhr.send(null);
    };

    function handleError(error) {
      console.error('package error:', error);
    };

    function runWithFS() {

      function assert(check, msg) {
        if (!check) throw msg + new Error().stack;
      }
      Module['FS_createPath']('/', 'art', true, true);
      Module['FS_createPath']('/art', 'beasts16', true, true);
      Module['FS_createPath']('/art', 'board16', true, true);
      Module['FS_createPath']('/art', 'folk16', true, true);
      Module['FS_createPath']('/art', 'fonts', true, true);
      Module['FS_createPath']('/art', 'hero', true, true);
      Module['FS_createPath']('/art', 'people16', true, true);
      Module['FS_createPath']('/art', 'tiles16', true, true);
      Module['FS_createPath']('/art', 'tiles32', true, true);
      Module['FS_createPath']('/art', 'title', true, true);
      Module['FS_createPath']('/art', 'ui16', true, true);
      Module['FS_createPath']('/', 'audio', true, true);
      Module['FS_createPath']('/audio', 'sfx', true, true);
      Module['FS_createPath']('/', 'data', true, true);
      Module['FS_createPath']('/', 'maps', true, true);
      Module['FS_createPath']('/', 'modes', true, true);
      Module['FS_createPath']('/', 'src', true, true);
      Module['FS_createPath']('/src', 'render', true, true);
      Module['FS_createPath']('/', 'tests', true, true);

      function DataRequest(start, end, crunched, audio) {
        this.start = start;
        this.end = end;
        this.crunched = crunched;
        this.audio = audio;
      }
      DataRequest.prototype = {
        requests: {},
        open: function(mode, name) {
          this.name = name;
          this.requests[name] = this;
          Module['addRunDependency']('fp ' + this.name);
        },
        send: function() {},
        onload: function() {
          var byteArray = this.byteArray.subarray(this.start, this.end);

          this.finish(byteArray);

        },
        finish: function(byteArray) {
          var that = this;

        Module['FS_createDataFile'](this.name, null, byteArray, true, true, true); // canOwn this data in the filesystem, it is a slide into the heap that will never change
        Module['removeRunDependency']('fp ' + that.name);

        this.requests[this.name] = null;
      }
    };

    var files = metadata.files;
    for (i = 0; i < files.length; ++i) {
      new DataRequest(files[i].start, files[i].end, files[i].crunched, files[i].audio).open('GET', files[i].filename);
    }


    var indexedDB = window.indexedDB || window.mozIndexedDB || window.webkitIndexedDB || window.msIndexedDB;
    var IDB_RO = "readonly";
    var IDB_RW = "readwrite";
    var DB_NAME = "EM_PRELOAD_CACHE";
    var DB_VERSION = 1;
    var METADATA_STORE_NAME = 'METADATA';
    var PACKAGE_STORE_NAME = 'PACKAGES';
    function openDatabase(callback, errback) {
      try {
        var openRequest = indexedDB.open(DB_NAME, DB_VERSION);
      } catch (e) {
        return errback(e);
      }
      openRequest.onupgradeneeded = function(event) {
        var db = event.target.result;

        if(db.objectStoreNames.contains(PACKAGE_STORE_NAME)) {
          db.deleteObjectStore(PACKAGE_STORE_NAME);
        }
        var packages = db.createObjectStore(PACKAGE_STORE_NAME);

        if(db.objectStoreNames.contains(METADATA_STORE_NAME)) {
          db.deleteObjectStore(METADATA_STORE_NAME);
        }
        var metadata = db.createObjectStore(METADATA_STORE_NAME);
      };
      openRequest.onsuccess = function(event) {
        var db = event.target.result;
        callback(db);
      };
      openRequest.onerror = function(error) {
        errback(error);
      };
    };

    /* Check if there's a cached package, and if so whether it's the latest available */
    function checkCachedPackage(db, packageName, callback, errback) {
      var transaction = db.transaction([METADATA_STORE_NAME], IDB_RO);
      var metadata = transaction.objectStore(METADATA_STORE_NAME);

      var getRequest = metadata.get("metadata/" + packageName);
      getRequest.onsuccess = function(event) {
        var result = event.target.result;
        if (!result) {
          return callback(false);
        } else {
          return callback(PACKAGE_UUID === result.uuid);
        }
      };
      getRequest.onerror = function(error) {
        errback(error);
      };
    };

    function fetchCachedPackage(db, packageName, callback, errback) {
      var transaction = db.transaction([PACKAGE_STORE_NAME], IDB_RO);
      var packages = transaction.objectStore(PACKAGE_STORE_NAME);

      var getRequest = packages.get("package/" + packageName);
      getRequest.onsuccess = function(event) {
        var result = event.target.result;
        callback(result);
      };
      getRequest.onerror = function(error) {
        errback(error);
      };
    };

    function cacheRemotePackage(db, packageName, packageData, packageMeta, callback, errback) {
      var transaction_packages = db.transaction([PACKAGE_STORE_NAME], IDB_RW);
      var packages = transaction_packages.objectStore(PACKAGE_STORE_NAME);

      var putPackageRequest = packages.put(packageData, "package/" + packageName);
      putPackageRequest.onsuccess = function(event) {
        var transaction_metadata = db.transaction([METADATA_STORE_NAME], IDB_RW);
        var metadata = transaction_metadata.objectStore(METADATA_STORE_NAME);
        var putMetadataRequest = metadata.put(packageMeta, "metadata/" + packageName);
        putMetadataRequest.onsuccess = function(event) {
          callback(packageData);
        };
        putMetadataRequest.onerror = function(error) {
          errback(error);
        };
      };
      putPackageRequest.onerror = function(error) {
        errback(error);
      };
    };

    function processPackageData(arrayBuffer) {
      Module.finishedDataFileDownloads++;
      assert(arrayBuffer, 'Loading data file failed.');
      assert(arrayBuffer instanceof ArrayBuffer, 'bad input to processPackageData');
      var byteArray = new Uint8Array(arrayBuffer);
      var curr;

        // copy the entire loaded file into a spot in the heap. Files will refer to slices in that. They cannot be freed though
        // (we may be allocating before malloc is ready, during startup).
        if (Module['SPLIT_MEMORY']) Module.printErr('warning: you should run the file packager with --no-heap-copy when SPLIT_MEMORY is used, otherwise copying into the heap may fail due to the splitting');
        var ptr = Module['getMemory'](byteArray.length);
        Module['HEAPU8'].set(byteArray, ptr);
        DataRequest.prototype.byteArray = Module['HEAPU8'].subarray(ptr, ptr+byteArray.length);

        var files = metadata.files;
        for (i = 0; i < files.length; ++i) {
          DataRequest.prototype.requests[files[i].filename].onload();
        }
        Module['removeRunDependency']('datafile_game.data');

      };
      Module['addRunDependency']('datafile_game.data');

      if (!Module.preloadResults) Module.preloadResults = {};

      function preloadFallback(error) {
        console.error(error);
        console.error('falling back to default preload behavior');
        fetchRemotePackage(REMOTE_PACKAGE_NAME, REMOTE_PACKAGE_SIZE, processPackageData, handleError);
      };

      openDatabase(
        function(db) {
          checkCachedPackage(db, PACKAGE_PATH + PACKAGE_NAME,
            function(useCached) {
              Module.preloadResults[PACKAGE_NAME] = {fromCache: useCached};
              if (useCached) {
                console.info('loading ' + PACKAGE_NAME + ' from cache');
                fetchCachedPackage(db, PACKAGE_PATH + PACKAGE_NAME, processPackageData, preloadFallback);
              } else {
                console.info('loading ' + PACKAGE_NAME + ' from remote');
                fetchRemotePackage(REMOTE_PACKAGE_NAME, REMOTE_PACKAGE_SIZE,
                  function(packageData) {
                    cacheRemotePackage(db, PACKAGE_PATH + PACKAGE_NAME, packageData, {uuid:PACKAGE_UUID}, processPackageData,
                      function(error) {
                        console.error(error);
                        processPackageData(packageData);
                      });
                  }
                  , preloadFallback);
              }
            }
            , preloadFallback);
        }
        , preloadFallback);

      if (Module['setStatus']) Module['setStatus']('Downloading...');

    }
    if (Module['calledRun']) {
      runWithFS();
    } else {
      if (!Module['preRun']) Module['preRun'] = [];
      Module["preRun"].push(runWithFS); // FS is not initialized yet, wait for it
    }

  }
  loadPackage({"package_uuid":"82e93b9a-646b-4092-b466-259f6e126b5c","remote_package_size":1977707,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":10711,"end":12291,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":12291,"end":13907,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":13907,"end":15503,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":15503,"end":70759,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":70759,"end":75111,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":75111,"end":129459,"audio":false},{"filename":"/art/fonts/Cinzel-Bold.ttf","crunched":0,"start":129459,"end":198227,"audio":false},{"filename":"/art/fonts/Cinzel-OFL.txt","crunched":0,"start":198227,"end":202610,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":202610,"end":203288,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":203288,"end":205594,"audio":false},{"filename":"/art/people16/aldo.png","crunched":0,"start":205594,"end":207550,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":207550,"end":209494,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":209494,"end":211480,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":211480,"end":213494,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":213494,"end":215157,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":215157,"end":217056,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":217056,"end":218912,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":218912,"end":220885,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":220885,"end":222894,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":222894,"end":224819,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":224819,"end":226646,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":226646,"end":228303,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":228303,"end":230438,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":230438,"end":231760,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":231760,"end":233670,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":233670,"end":235653,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":235653,"end":237415,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":237415,"end":240519,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":240519,"end":241719,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":241719,"end":254377,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":254377,"end":271210,"audio":false},{"filename":"/art/tiles32/keep.png","crunched":0,"start":271210,"end":273173,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":273173,"end":541465,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":541465,"end":541833,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":541833,"end":542770,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":542770,"end":543400,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":543400,"end":544768,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":544768,"end":688137,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":688137,"end":696245,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":696245,"end":704460,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":704460,"end":712596,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":712596,"end":720903,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":720903,"end":729109,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":729109,"end":736143,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":736143,"end":744674,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":744674,"end":752257,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":752257,"end":758646,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":758646,"end":765548,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":765548,"end":775955,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":775955,"end":783749,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":783749,"end":792890,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":792890,"end":801068,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":801068,"end":809457,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":809457,"end":817413,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":817413,"end":825191,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":825191,"end":833075,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":833075,"end":840540,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":840540,"end":847453,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":847453,"end":855523,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":855523,"end":865295,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":865295,"end":874492,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":874492,"end":896339,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":896339,"end":906001,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":906001,"end":915570,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":915570,"end":933926,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":933926,"end":943528,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":943528,"end":955305,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":955305,"end":966868,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":966868,"end":983107,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":983107,"end":993362,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":993362,"end":1006300,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":1006300,"end":1017793,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":1017793,"end":1027218,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":1027218,"end":1046584,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":1046584,"end":1058974,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":1058974,"end":1080012,"audio":true},{"filename":"/conf.lua","crunched":0,"start":1080012,"end":1080374,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":1080374,"end":1081749,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":1081749,"end":1085420,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":1085420,"end":1093420,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":1093420,"end":1093663,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":1093663,"end":1095542,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":1095542,"end":1096370,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":1096370,"end":1099193,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":1099193,"end":1099760,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":1099760,"end":1101169,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":1101169,"end":1103944,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":1103944,"end":1112307,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":1112307,"end":1115688,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":1115688,"end":1118774,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":1118774,"end":1120270,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":1120270,"end":1122420,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":1122420,"end":1125523,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":1125523,"end":1126132,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":1126132,"end":1130903,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":1130903,"end":1145057,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":1145057,"end":1164567,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":1164567,"end":1165970,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":1165970,"end":1186190,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":1186190,"end":1188200,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":1188200,"end":1202481,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":1202481,"end":1215284,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":1215284,"end":1218647,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":1218647,"end":1219575,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":1219575,"end":1220325,"audio":false},{"filename":"/main.lua","crunched":0,"start":1220325,"end":1256022,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":1256022,"end":1256968,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":1256968,"end":1259299,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":1259299,"end":1293521,"audio":false},{"filename":"/maps/room32.lua","crunched":0,"start":1293521,"end":1294073,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":1294073,"end":1295463,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":1295463,"end":1296590,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":1296590,"end":1298797,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":1298797,"end":1299089,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":1299089,"end":1312325,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":1312325,"end":1362136,"audio":false},{"filename":"/modes/room32.lua","crunched":0,"start":1362136,"end":1362551,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":1362551,"end":1368743,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":1368743,"end":1386900,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":1386900,"end":1390192,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":1390192,"end":1446493,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":1446493,"end":1454552,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":1454552,"end":1464176,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":1464176,"end":1480229,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":1480229,"end":1511999,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":1511999,"end":1513521,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":1513521,"end":1529780,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":1529780,"end":1532549,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":1532549,"end":1536330,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":1536330,"end":1553987,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":1553987,"end":1679568,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":1679568,"end":1701731,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":1701731,"end":1728013,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":1728013,"end":1744935,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":1744935,"end":1794424,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":1794424,"end":1795505,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":1795505,"end":1806461,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":1806461,"end":1842151,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":1842151,"end":1849015,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":1849015,"end":1852266,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":1852266,"end":1862414,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":1862414,"end":1865418,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":1865418,"end":1873296,"audio":false},{"filename":"/tests/bot.lua","crunched":0,"start":1873296,"end":1884375,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":1884375,"end":1884777,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":1884777,"end":1974211,"audio":false},{"filename":"/tests/smoke.lua","crunched":0,"start":1974211,"end":1977707,"audio":false}]});

})();
