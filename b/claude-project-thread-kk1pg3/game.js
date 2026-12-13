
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
  loadPackage({"package_uuid":"804b0122-6717-4168-8792-5ba4a8a98b77","remote_package_size":2050927,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":10711,"end":12291,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":12291,"end":13907,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":13907,"end":15503,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":15503,"end":70759,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":70759,"end":75111,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":75111,"end":129459,"audio":false},{"filename":"/art/fonts/Cinzel-Bold.ttf","crunched":0,"start":129459,"end":198227,"audio":false},{"filename":"/art/fonts/Cinzel-OFL.txt","crunched":0,"start":198227,"end":202610,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":202610,"end":203288,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":203288,"end":205594,"audio":false},{"filename":"/art/people16/aldo.png","crunched":0,"start":205594,"end":207550,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":207550,"end":209494,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":209494,"end":211480,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":211480,"end":213494,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":213494,"end":215157,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":215157,"end":217056,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":217056,"end":218912,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":218912,"end":220885,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":220885,"end":222894,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":222894,"end":224819,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":224819,"end":226646,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":226646,"end":228303,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":228303,"end":230438,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":230438,"end":231760,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":231760,"end":233670,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":233670,"end":235653,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":235653,"end":237415,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":237415,"end":240519,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":240519,"end":241719,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":241719,"end":254377,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":254377,"end":271210,"audio":false},{"filename":"/art/tiles32/keep.png","crunched":0,"start":271210,"end":273173,"audio":false},{"filename":"/art/tiles32/keep32.png","crunched":0,"start":273173,"end":336477,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":336477,"end":604769,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":604769,"end":605137,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":605137,"end":606074,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":606074,"end":606704,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":606704,"end":608072,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":608072,"end":751441,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":751441,"end":759549,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":759549,"end":767764,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":767764,"end":775900,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":775900,"end":784207,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":784207,"end":792413,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":792413,"end":799447,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":799447,"end":807978,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":807978,"end":815561,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":815561,"end":821950,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":821950,"end":828852,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":828852,"end":839259,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":839259,"end":847053,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":847053,"end":856194,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":856194,"end":864372,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":864372,"end":872761,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":872761,"end":880717,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":880717,"end":888495,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":888495,"end":896379,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":896379,"end":903844,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":903844,"end":910757,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":910757,"end":918827,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":918827,"end":928599,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":928599,"end":937796,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":937796,"end":959643,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":959643,"end":969305,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":969305,"end":978874,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":978874,"end":997230,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":997230,"end":1006832,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":1006832,"end":1018609,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":1018609,"end":1030172,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":1030172,"end":1046411,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":1046411,"end":1056666,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":1056666,"end":1069604,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":1069604,"end":1081097,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":1081097,"end":1090522,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":1090522,"end":1109888,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":1109888,"end":1122278,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":1122278,"end":1143316,"audio":true},{"filename":"/conf.lua","crunched":0,"start":1143316,"end":1143678,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":1143678,"end":1145053,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":1145053,"end":1148724,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":1148724,"end":1156724,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":1156724,"end":1156967,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":1156967,"end":1158846,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":1158846,"end":1159674,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":1159674,"end":1162497,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":1162497,"end":1163064,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":1163064,"end":1164473,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":1164473,"end":1167248,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":1167248,"end":1175611,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":1175611,"end":1178992,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":1178992,"end":1182078,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":1182078,"end":1183574,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":1183574,"end":1185724,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":1185724,"end":1188827,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":1188827,"end":1189436,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":1189436,"end":1194207,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":1194207,"end":1208361,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":1208361,"end":1227871,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":1227871,"end":1229274,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":1229274,"end":1249494,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":1249494,"end":1251504,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":1251504,"end":1270068,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":1270068,"end":1287115,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":1287115,"end":1290478,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":1290478,"end":1291406,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":1291406,"end":1292156,"audio":false},{"filename":"/main.lua","crunched":0,"start":1292156,"end":1327853,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":1327853,"end":1328799,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":1328799,"end":1331130,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":1331130,"end":1365352,"audio":false},{"filename":"/maps/room32.lua","crunched":0,"start":1365352,"end":1367222,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":1367222,"end":1368612,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":1368612,"end":1369739,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":1369739,"end":1371946,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":1371946,"end":1372238,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":1372238,"end":1385474,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":1385474,"end":1435285,"audio":false},{"filename":"/modes/room32.lua","crunched":0,"start":1435285,"end":1435700,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":1435700,"end":1441892,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":1441892,"end":1460049,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":1460049,"end":1463341,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":1463341,"end":1519642,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":1519642,"end":1527701,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":1527701,"end":1537325,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":1537325,"end":1553378,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":1553378,"end":1585148,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":1585148,"end":1586670,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":1586670,"end":1602929,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":1602929,"end":1605698,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":1605698,"end":1609479,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":1609479,"end":1627207,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":1627207,"end":1752788,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":1752788,"end":1774951,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":1774951,"end":1801233,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":1801233,"end":1818155,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":1818155,"end":1867644,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":1867644,"end":1868725,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":1868725,"end":1879681,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":1879681,"end":1915371,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":1915371,"end":1922235,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":1922235,"end":1925486,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":1925486,"end":1935634,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":1935634,"end":1938638,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":1938638,"end":1946516,"audio":false},{"filename":"/tests/bot.lua","crunched":0,"start":1946516,"end":1957595,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":1957595,"end":1957997,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":1957997,"end":2047431,"audio":false},{"filename":"/tests/smoke.lua","crunched":0,"start":2047431,"end":2050927,"audio":false}]});

})();
