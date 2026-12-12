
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
  loadPackage({"package_uuid":"7faf9121-5446-4078-b241-14eabbd592ca","remote_package_size":1960971,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":10711,"end":12291,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":12291,"end":13907,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":13907,"end":15503,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":15503,"end":70759,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":70759,"end":75111,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":75111,"end":129459,"audio":false},{"filename":"/art/fonts/Cinzel-Bold.ttf","crunched":0,"start":129459,"end":198227,"audio":false},{"filename":"/art/fonts/Cinzel-OFL.txt","crunched":0,"start":198227,"end":202610,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":202610,"end":203288,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":203288,"end":204744,"audio":false},{"filename":"/art/people16/aldo.png","crunched":0,"start":204744,"end":206700,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":206700,"end":208644,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":208644,"end":210630,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":210630,"end":212644,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":212644,"end":214307,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":214307,"end":216206,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":216206,"end":218062,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":218062,"end":220035,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":220035,"end":222044,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":222044,"end":223969,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":223969,"end":225796,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":225796,"end":227453,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":227453,"end":229588,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":229588,"end":230910,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":230910,"end":232820,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":232820,"end":234803,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":234803,"end":236565,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":236565,"end":239669,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":239669,"end":240869,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":240869,"end":253527,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":253527,"end":270360,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":270360,"end":538652,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":538652,"end":539020,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":539020,"end":539957,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":539957,"end":540587,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":540587,"end":541955,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":541955,"end":685324,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":685324,"end":693432,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":693432,"end":701647,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":701647,"end":709783,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":709783,"end":718090,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":718090,"end":726296,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":726296,"end":733330,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":733330,"end":741861,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":741861,"end":749444,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":749444,"end":755833,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":755833,"end":762735,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":762735,"end":773142,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":773142,"end":780936,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":780936,"end":790077,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":790077,"end":798255,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":798255,"end":806644,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":806644,"end":814600,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":814600,"end":822378,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":822378,"end":830262,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":830262,"end":837727,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":837727,"end":844640,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":844640,"end":852710,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":852710,"end":862482,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":862482,"end":871679,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":871679,"end":893526,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":893526,"end":903188,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":903188,"end":912757,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":912757,"end":931113,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":931113,"end":940715,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":940715,"end":952492,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":952492,"end":964055,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":964055,"end":980294,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":980294,"end":990549,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":990549,"end":1003487,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":1003487,"end":1014980,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":1014980,"end":1024405,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":1024405,"end":1043771,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":1043771,"end":1056161,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":1056161,"end":1077199,"audio":true},{"filename":"/conf.lua","crunched":0,"start":1077199,"end":1077561,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":1077561,"end":1078936,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":1078936,"end":1082607,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":1082607,"end":1090607,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":1090607,"end":1090850,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":1090850,"end":1092729,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":1092729,"end":1093557,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":1093557,"end":1096380,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":1096380,"end":1096947,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":1096947,"end":1098356,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":1098356,"end":1101131,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":1101131,"end":1109494,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":1109494,"end":1112875,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":1112875,"end":1115961,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":1115961,"end":1117457,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":1117457,"end":1119607,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":1119607,"end":1122710,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":1122710,"end":1123319,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":1123319,"end":1128090,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":1128090,"end":1142244,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":1142244,"end":1161754,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":1161754,"end":1163157,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":1163157,"end":1183377,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":1183377,"end":1185387,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":1185387,"end":1199668,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":1199668,"end":1212224,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":1212224,"end":1215587,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":1215587,"end":1216515,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":1216515,"end":1217265,"audio":false},{"filename":"/main.lua","crunched":0,"start":1217265,"end":1252503,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":1252503,"end":1253449,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":1253449,"end":1255780,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":1255780,"end":1290002,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":1290002,"end":1291392,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":1291392,"end":1292519,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":1292519,"end":1294726,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":1294726,"end":1295018,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":1295018,"end":1308254,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":1308254,"end":1358065,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":1358065,"end":1364257,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":1364257,"end":1382414,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":1382414,"end":1385706,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":1385706,"end":1442007,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":1442007,"end":1450066,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":1450066,"end":1459690,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":1459690,"end":1475743,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":1475743,"end":1507513,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":1507513,"end":1509035,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":1509035,"end":1525294,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":1525294,"end":1528063,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":1528063,"end":1531844,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":1531844,"end":1549501,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":1549501,"end":1675082,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":1675082,"end":1697245,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":1697245,"end":1713757,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":1713757,"end":1730679,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":1730679,"end":1777688,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":1777688,"end":1778769,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":1778769,"end":1789725,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":1789725,"end":1825415,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":1825415,"end":1832279,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":1832279,"end":1835530,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":1835530,"end":1845678,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":1845678,"end":1848682,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":1848682,"end":1856560,"audio":false},{"filename":"/tests/bot.lua","crunched":0,"start":1856560,"end":1867639,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":1867639,"end":1868041,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":1868041,"end":1957475,"audio":false},{"filename":"/tests/smoke.lua","crunched":0,"start":1957475,"end":1960971,"audio":false}]});

})();
