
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
  loadPackage({"package_uuid":"540f1126-31ab-4b97-85b6-4f4a05c26b13","remote_package_size":1961925,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":10711,"end":12291,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":12291,"end":13907,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":13907,"end":15503,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":15503,"end":70759,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":70759,"end":75111,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":75111,"end":129459,"audio":false},{"filename":"/art/fonts/Cinzel-Bold.ttf","crunched":0,"start":129459,"end":198227,"audio":false},{"filename":"/art/fonts/Cinzel-OFL.txt","crunched":0,"start":198227,"end":202610,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":202610,"end":203288,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":203288,"end":205698,"audio":false},{"filename":"/art/people16/aldo.png","crunched":0,"start":205698,"end":207654,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":207654,"end":209598,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":209598,"end":211584,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":211584,"end":213598,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":213598,"end":215261,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":215261,"end":217160,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":217160,"end":219016,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":219016,"end":220989,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":220989,"end":222998,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":222998,"end":224923,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":224923,"end":226750,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":226750,"end":228407,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":228407,"end":230542,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":230542,"end":231864,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":231864,"end":233774,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":233774,"end":235757,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":235757,"end":237519,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":237519,"end":240623,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":240623,"end":241823,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":241823,"end":254481,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":254481,"end":271314,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":271314,"end":539606,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":539606,"end":539974,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":539974,"end":540911,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":540911,"end":541541,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":541541,"end":542909,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":542909,"end":686278,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":686278,"end":694386,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":694386,"end":702601,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":702601,"end":710737,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":710737,"end":719044,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":719044,"end":727250,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":727250,"end":734284,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":734284,"end":742815,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":742815,"end":750398,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":750398,"end":756787,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":756787,"end":763689,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":763689,"end":774096,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":774096,"end":781890,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":781890,"end":791031,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":791031,"end":799209,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":799209,"end":807598,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":807598,"end":815554,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":815554,"end":823332,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":823332,"end":831216,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":831216,"end":838681,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":838681,"end":845594,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":845594,"end":853664,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":853664,"end":863436,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":863436,"end":872633,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":872633,"end":894480,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":894480,"end":904142,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":904142,"end":913711,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":913711,"end":932067,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":932067,"end":941669,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":941669,"end":953446,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":953446,"end":965009,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":965009,"end":981248,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":981248,"end":991503,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":991503,"end":1004441,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":1004441,"end":1015934,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":1015934,"end":1025359,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":1025359,"end":1044725,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":1044725,"end":1057115,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":1057115,"end":1078153,"audio":true},{"filename":"/conf.lua","crunched":0,"start":1078153,"end":1078515,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":1078515,"end":1079890,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":1079890,"end":1083561,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":1083561,"end":1091561,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":1091561,"end":1091804,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":1091804,"end":1093683,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":1093683,"end":1094511,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":1094511,"end":1097334,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":1097334,"end":1097901,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":1097901,"end":1099310,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":1099310,"end":1102085,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":1102085,"end":1110448,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":1110448,"end":1113829,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":1113829,"end":1116915,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":1116915,"end":1118411,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":1118411,"end":1120561,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":1120561,"end":1123664,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":1123664,"end":1124273,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":1124273,"end":1129044,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":1129044,"end":1143198,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":1143198,"end":1162708,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":1162708,"end":1164111,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":1164111,"end":1184331,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":1184331,"end":1186341,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":1186341,"end":1200622,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":1200622,"end":1213178,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":1213178,"end":1216541,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":1216541,"end":1217469,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":1217469,"end":1218219,"audio":false},{"filename":"/main.lua","crunched":0,"start":1218219,"end":1253457,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":1253457,"end":1254403,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":1254403,"end":1256734,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":1256734,"end":1290956,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":1290956,"end":1292346,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":1292346,"end":1293473,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":1293473,"end":1295680,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":1295680,"end":1295972,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":1295972,"end":1309208,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":1309208,"end":1359019,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":1359019,"end":1365211,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":1365211,"end":1383368,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":1383368,"end":1386660,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":1386660,"end":1442961,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":1442961,"end":1451020,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":1451020,"end":1460644,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":1460644,"end":1476697,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":1476697,"end":1508467,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":1508467,"end":1509989,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":1509989,"end":1526248,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":1526248,"end":1529017,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":1529017,"end":1532798,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":1532798,"end":1550455,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":1550455,"end":1676036,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":1676036,"end":1698199,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":1698199,"end":1714711,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":1714711,"end":1731633,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":1731633,"end":1778642,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":1778642,"end":1779723,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":1779723,"end":1790679,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":1790679,"end":1826369,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":1826369,"end":1833233,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":1833233,"end":1836484,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":1836484,"end":1846632,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":1846632,"end":1849636,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":1849636,"end":1857514,"audio":false},{"filename":"/tests/bot.lua","crunched":0,"start":1857514,"end":1868593,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":1868593,"end":1868995,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":1868995,"end":1958429,"audio":false},{"filename":"/tests/smoke.lua","crunched":0,"start":1958429,"end":1961925,"audio":false}]});

})();
