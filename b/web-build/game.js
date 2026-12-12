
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
  loadPackage({"package_uuid":"c6290e3f-f744-4f0c-8a8a-7c3cd1f2ceda","remote_package_size":1836451,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":10711,"end":12291,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":12291,"end":13907,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":13907,"end":15503,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":15503,"end":70759,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":70759,"end":75111,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":75111,"end":129459,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":129459,"end":130137,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":130137,"end":131593,"audio":false},{"filename":"/art/people16/aldo.png","crunched":0,"start":131593,"end":133549,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":133549,"end":135493,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":135493,"end":137479,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":137479,"end":139493,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":139493,"end":141156,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":141156,"end":143055,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":143055,"end":144911,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":144911,"end":146884,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":146884,"end":148893,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":148893,"end":150818,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":150818,"end":152645,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":152645,"end":154302,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":154302,"end":156437,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":156437,"end":157759,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":157759,"end":159669,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":159669,"end":161652,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":161652,"end":163414,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":163414,"end":166518,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":166518,"end":167718,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":167718,"end":178774,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":178774,"end":195468,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":195468,"end":463760,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":463760,"end":464128,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":464128,"end":465065,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":465065,"end":465652,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":465652,"end":467020,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":467020,"end":610389,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":610389,"end":618497,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":618497,"end":626712,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":626712,"end":634848,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":634848,"end":643155,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":643155,"end":651361,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":651361,"end":658395,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":658395,"end":666926,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":666926,"end":674509,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":674509,"end":680898,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":680898,"end":687800,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":687800,"end":698207,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":698207,"end":706001,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":706001,"end":715142,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":715142,"end":723320,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":723320,"end":731709,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":731709,"end":739665,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":739665,"end":747443,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":747443,"end":755327,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":755327,"end":762792,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":762792,"end":769705,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":769705,"end":777775,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":777775,"end":787547,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":787547,"end":796744,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":796744,"end":818591,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":818591,"end":828253,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":828253,"end":837822,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":837822,"end":856178,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":856178,"end":865780,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":865780,"end":877557,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":877557,"end":889120,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":889120,"end":905359,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":905359,"end":915614,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":915614,"end":928552,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":928552,"end":940045,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":940045,"end":949470,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":949470,"end":968836,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":968836,"end":981226,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":981226,"end":1002264,"audio":true},{"filename":"/conf.lua","crunched":0,"start":1002264,"end":1002626,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":1002626,"end":1003987,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":1003987,"end":1007658,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":1007658,"end":1015658,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":1015658,"end":1015901,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":1015901,"end":1017780,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":1017780,"end":1018608,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":1018608,"end":1021431,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":1021431,"end":1021998,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":1021998,"end":1023407,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":1023407,"end":1026182,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":1026182,"end":1034545,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":1034545,"end":1037926,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":1037926,"end":1040696,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":1040696,"end":1042192,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":1042192,"end":1044342,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":1044342,"end":1047445,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":1047445,"end":1048054,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":1048054,"end":1051227,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":1051227,"end":1064584,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":1064584,"end":1084094,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":1084094,"end":1085497,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":1085497,"end":1105717,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":1105717,"end":1107727,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":1107727,"end":1120552,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":1120552,"end":1133146,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":1133146,"end":1136509,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":1136509,"end":1137437,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":1137437,"end":1138187,"audio":false},{"filename":"/main.lua","crunched":0,"start":1138187,"end":1170121,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":1170121,"end":1171067,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":1171067,"end":1173398,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":1173398,"end":1206985,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":1206985,"end":1208375,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":1208375,"end":1209502,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":1209502,"end":1211709,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":1211709,"end":1212001,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":1212001,"end":1224914,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":1224914,"end":1271639,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":1271639,"end":1277831,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":1277831,"end":1295988,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":1295988,"end":1299280,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":1299280,"end":1354232,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":1354232,"end":1362291,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":1362291,"end":1371915,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":1371915,"end":1387968,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":1387968,"end":1419738,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":1419738,"end":1421260,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":1421260,"end":1437519,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":1437519,"end":1440288,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":1440288,"end":1444069,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":1444069,"end":1461726,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":1461726,"end":1584942,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":1584942,"end":1604102,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":1604102,"end":1619340,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":1619340,"end":1636262,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":1636262,"end":1680752,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":1680752,"end":1681833,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":1681833,"end":1692789,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":1692789,"end":1721587,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":1721587,"end":1728451,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":1728451,"end":1731702,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":1731702,"end":1741850,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":1741850,"end":1744854,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":1744854,"end":1752732,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":1752732,"end":1753134,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":1753134,"end":1836451,"audio":false}]});

})();
