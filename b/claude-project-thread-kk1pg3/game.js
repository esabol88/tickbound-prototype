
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
  loadPackage({"package_uuid":"43ba0168-9acc-4675-a8a9-746468dc0b89","remote_package_size":1975150,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":10711,"end":12291,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":12291,"end":13907,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":13907,"end":15503,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":15503,"end":70759,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":70759,"end":75111,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":75111,"end":129459,"audio":false},{"filename":"/art/fonts/Cinzel-Bold.ttf","crunched":0,"start":129459,"end":198227,"audio":false},{"filename":"/art/fonts/Cinzel-OFL.txt","crunched":0,"start":198227,"end":202610,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":202610,"end":203288,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":203288,"end":205594,"audio":false},{"filename":"/art/people16/aldo.png","crunched":0,"start":205594,"end":207550,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":207550,"end":209494,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":209494,"end":211480,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":211480,"end":213494,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":213494,"end":215157,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":215157,"end":217056,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":217056,"end":218912,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":218912,"end":220885,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":220885,"end":222894,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":222894,"end":224819,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":224819,"end":226646,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":226646,"end":228303,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":228303,"end":230438,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":230438,"end":231760,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":231760,"end":233670,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":233670,"end":235653,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":235653,"end":237415,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":237415,"end":240519,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":240519,"end":241719,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":241719,"end":254377,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":254377,"end":271210,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":271210,"end":539502,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":539502,"end":539870,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":539870,"end":540807,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":540807,"end":541437,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":541437,"end":542805,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":542805,"end":686174,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":686174,"end":694282,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":694282,"end":702497,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":702497,"end":710633,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":710633,"end":718940,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":718940,"end":727146,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":727146,"end":734180,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":734180,"end":742711,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":742711,"end":750294,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":750294,"end":756683,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":756683,"end":763585,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":763585,"end":773992,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":773992,"end":781786,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":781786,"end":790927,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":790927,"end":799105,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":799105,"end":807494,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":807494,"end":815450,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":815450,"end":823228,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":823228,"end":831112,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":831112,"end":838577,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":838577,"end":845490,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":845490,"end":853560,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":853560,"end":863332,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":863332,"end":872529,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":872529,"end":894376,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":894376,"end":904038,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":904038,"end":913607,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":913607,"end":931963,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":931963,"end":941565,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":941565,"end":953342,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":953342,"end":964905,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":964905,"end":981144,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":981144,"end":991399,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":991399,"end":1004337,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":1004337,"end":1015830,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":1015830,"end":1025255,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":1025255,"end":1044621,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":1044621,"end":1057011,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":1057011,"end":1078049,"audio":true},{"filename":"/conf.lua","crunched":0,"start":1078049,"end":1078411,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":1078411,"end":1079786,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":1079786,"end":1083457,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":1083457,"end":1091457,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":1091457,"end":1091700,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":1091700,"end":1093579,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":1093579,"end":1094407,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":1094407,"end":1097230,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":1097230,"end":1097797,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":1097797,"end":1099206,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":1099206,"end":1101981,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":1101981,"end":1110344,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":1110344,"end":1113725,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":1113725,"end":1116811,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":1116811,"end":1118307,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":1118307,"end":1120457,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":1120457,"end":1123560,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":1123560,"end":1124169,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":1124169,"end":1128940,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":1128940,"end":1143094,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":1143094,"end":1162604,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":1162604,"end":1164007,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":1164007,"end":1184227,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":1184227,"end":1186237,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":1186237,"end":1200518,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":1200518,"end":1213074,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":1213074,"end":1216437,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":1216437,"end":1217365,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":1217365,"end":1218115,"audio":false},{"filename":"/main.lua","crunched":0,"start":1218115,"end":1253799,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":1253799,"end":1254745,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":1254745,"end":1257076,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":1257076,"end":1291298,"audio":false},{"filename":"/maps/room32.lua","crunched":0,"start":1291298,"end":1291850,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":1291850,"end":1293240,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":1293240,"end":1294367,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":1294367,"end":1296574,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":1296574,"end":1296866,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":1296866,"end":1310102,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":1310102,"end":1359913,"audio":false},{"filename":"/modes/room32.lua","crunched":0,"start":1359913,"end":1360328,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":1360328,"end":1366520,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":1366520,"end":1384677,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":1384677,"end":1387969,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":1387969,"end":1444270,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":1444270,"end":1452329,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":1452329,"end":1461953,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":1461953,"end":1478006,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":1478006,"end":1509776,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":1509776,"end":1511298,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":1511298,"end":1527557,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":1527557,"end":1530326,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":1530326,"end":1534107,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":1534107,"end":1551764,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":1551764,"end":1677345,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":1677345,"end":1699508,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":1699508,"end":1725790,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":1725790,"end":1742712,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":1742712,"end":1791867,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":1791867,"end":1792948,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":1792948,"end":1803904,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":1803904,"end":1839594,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":1839594,"end":1846458,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":1846458,"end":1849709,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":1849709,"end":1859857,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":1859857,"end":1862861,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":1862861,"end":1870739,"audio":false},{"filename":"/tests/bot.lua","crunched":0,"start":1870739,"end":1881818,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":1881818,"end":1882220,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":1882220,"end":1971654,"audio":false},{"filename":"/tests/smoke.lua","crunched":0,"start":1971654,"end":1975150,"audio":false}]});

})();
