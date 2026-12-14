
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
      Module['FS_createPath']('/art', 'dialogue', true, true);
      Module['FS_createPath']('/art', 'env32', true, true);
      Module['FS_createPath']('/art/env32', 'Examples', true, true);
      Module['FS_createPath']('/art', 'folk16', true, true);
      Module['FS_createPath']('/art', 'fonts', true, true);
      Module['FS_createPath']('/art', 'hart', true, true);
      Module['FS_createPath']('/art', 'hero', true, true);
      Module['FS_createPath']('/art', 'intro', true, true);
      Module['FS_createPath']('/art', 'music', true, true);
      Module['FS_createPath']('/art', 'people16', true, true);
      Module['FS_createPath']('/art', 'portraits', true, true);
      Module['FS_createPath']('/art', 'roster32', true, true);
      Module['FS_createPath']('/art', 'siege', true, true);
      Module['FS_createPath']('/art/siege', 'cast', true, true);
      Module['FS_createPath']('/art/siege', 'duels', true, true);
      Module['FS_createPath']('/art/siege', 'icons', true, true);
      Module['FS_createPath']('/art', 'splash', true, true);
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
  loadPackage({"package_uuid":"fc06a391-800b-4738-a92b-d091e6061cda","remote_package_size":44815469,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/dialogue/Default.png","crunched":0,"start":10711,"end":19628,"audio":false},{"filename":"/art/dialogue/Fade.png","crunched":0,"start":19628,"end":20983,"audio":false},{"filename":"/art/dialogue/Panel.png","crunched":0,"start":20983,"end":199270,"audio":false},{"filename":"/art/dialogue/Selected.png","crunched":0,"start":199270,"end":212111,"audio":false},{"filename":"/art/env32/CryptAndCastle.png","crunched":0,"start":212111,"end":310531,"audio":false},{"filename":"/art/env32/Examples/Hall.csv","crunched":0,"start":310531,"end":310988,"audio":false},{"filename":"/art/env32/Examples/Hall.png","crunched":0,"start":310988,"end":572390,"audio":false},{"filename":"/art/env32/Examples/Keep.csv","crunched":0,"start":572390,"end":572843,"audio":false},{"filename":"/art/env32/Examples/Light.png","crunched":0,"start":572843,"end":702684,"audio":false},{"filename":"/art/env32/Examples/Lit.png","crunched":0,"start":702684,"end":992170,"audio":false},{"filename":"/art/env32/Examples/Recessed-Keep.png","crunched":0,"start":992170,"end":1393788,"audio":false},{"filename":"/art/env32/Examples/Unlit.png","crunched":0,"start":1393788,"end":1692677,"audio":false},{"filename":"/art/env32/Examples/placements.json","crunched":0,"start":1692677,"end":1692891,"audio":false},{"filename":"/art/env32/Flagstones.png","crunched":0,"start":1692891,"end":1716877,"audio":false},{"filename":"/art/env32/Furnishings.png","crunched":0,"start":1716877,"end":1946554,"audio":false},{"filename":"/art/env32/Furniture.csv","crunched":0,"start":1946554,"end":1946903,"audio":false},{"filename":"/art/env32/Index.csv","crunched":0,"start":1946903,"end":1970990,"audio":false},{"filename":"/art/env32/Keep.png","crunched":0,"start":1970990,"end":1980778,"audio":false},{"filename":"/art/env32/Pass.png","crunched":0,"start":1980778,"end":1999661,"audio":false},{"filename":"/art/env32/README.txt","crunched":0,"start":1999661,"end":2000851,"audio":false},{"filename":"/art/env32/Stairs32-README.txt","crunched":0,"start":2000851,"end":2001070,"audio":false},{"filename":"/art/env32/Stairs32.png","crunched":0,"start":2001070,"end":2014677,"audio":false},{"filename":"/art/env32/Walls.png","crunched":0,"start":2014677,"end":2283076,"audio":false},{"filename":"/art/env32/Wear.png","crunched":0,"start":2283076,"end":2283424,"audio":false},{"filename":"/art/env32/Weathering.png","crunched":0,"start":2283424,"end":2297683,"audio":false},{"filename":"/art/env32/World.png","crunched":0,"start":2297683,"end":2707756,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":2707756,"end":2709336,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":2709336,"end":2710952,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":2710952,"end":2712548,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":2712548,"end":2767804,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":2767804,"end":2772156,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":2772156,"end":2826504,"audio":false},{"filename":"/art/fonts/Cinzel-Bold.ttf","crunched":0,"start":2826504,"end":2895272,"audio":false},{"filename":"/art/fonts/Cinzel-OFL.txt","crunched":0,"start":2895272,"end":2899655,"audio":false},{"filename":"/art/fonts/Liberation-LICENSE.txt","crunched":0,"start":2899655,"end":2905411,"audio":false},{"filename":"/art/fonts/LiberationSans-Bold.ttf","crunched":0,"start":2905411,"end":3319979,"audio":false},{"filename":"/art/fonts/LiberationSans-Regular.ttf","crunched":0,"start":3319979,"end":3730799,"audio":false},{"filename":"/art/fonts/Noto-LICENSE.txt","crunched":0,"start":3730799,"end":3736007,"audio":false},{"filename":"/art/fonts/NotoSerif-Regular.ttf","crunched":0,"start":3736007,"end":4324883,"audio":false},{"filename":"/art/hart/Lodgings.png","crunched":0,"start":4324883,"end":4624968,"audio":false},{"filename":"/art/hart/Taproom.png","crunched":0,"start":4624968,"end":4887738,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":4887738,"end":4888416,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":4888416,"end":4890722,"audio":false},{"filename":"/art/hero/captain32.png","crunched":0,"start":4890722,"end":4909157,"audio":false},{"filename":"/art/intro/intro.ogv","crunched":0,"start":4909157,"end":23442834,"audio":false},{"filename":"/art/intro/last.jpg","crunched":0,"start":23442834,"end":23770156,"audio":false},{"filename":"/art/intro/menu.jpg","crunched":0,"start":23770156,"end":24090482,"audio":false},{"filename":"/art/music/ascent.ogg","crunched":0,"start":24090482,"end":24736449,"audio":true},{"filename":"/art/music/title_loop.ogg","crunched":0,"start":24736449,"end":25342967,"audio":true},{"filename":"/art/people16/aldo.png","crunched":0,"start":25342967,"end":25344923,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":25344923,"end":25346867,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":25346867,"end":25348853,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":25348853,"end":25350867,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":25350867,"end":25352530,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":25352530,"end":25354429,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":25354429,"end":25356285,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":25356285,"end":25358258,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":25358258,"end":25360267,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":25360267,"end":25362192,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":25362192,"end":25364019,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":25364019,"end":25365676,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":25365676,"end":25367811,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":25367811,"end":25369133,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":25369133,"end":25371043,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":25371043,"end":25373026,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":25373026,"end":25374788,"audio":false},{"filename":"/art/portraits/Cuthred.png","crunched":0,"start":25374788,"end":27962485,"audio":false},{"filename":"/art/roster32/04.png","crunched":0,"start":27962485,"end":27998634,"audio":false},{"filename":"/art/roster32/05.png","crunched":0,"start":27998634,"end":28037365,"audio":false},{"filename":"/art/roster32/06.png","crunched":0,"start":28037365,"end":28073206,"audio":false},{"filename":"/art/roster32/07.png","crunched":0,"start":28073206,"end":28114839,"audio":false},{"filename":"/art/roster32/08.png","crunched":0,"start":28114839,"end":28150581,"audio":false},{"filename":"/art/roster32/09.png","crunched":0,"start":28150581,"end":28192903,"audio":false},{"filename":"/art/roster32/10.png","crunched":0,"start":28192903,"end":28226038,"audio":false},{"filename":"/art/roster32/11.png","crunched":0,"start":28226038,"end":28263935,"audio":false},{"filename":"/art/roster32/12.png","crunched":0,"start":28263935,"end":28298677,"audio":false},{"filename":"/art/roster32/13.png","crunched":0,"start":28298677,"end":28334442,"audio":false},{"filename":"/art/roster32/14.png","crunched":0,"start":28334442,"end":28370748,"audio":false},{"filename":"/art/roster32/15.png","crunched":0,"start":28370748,"end":28415088,"audio":false},{"filename":"/art/roster32/16.png","crunched":0,"start":28415088,"end":28451952,"audio":false},{"filename":"/art/roster32/17.png","crunched":0,"start":28451952,"end":28493110,"audio":false},{"filename":"/art/roster32/18.png","crunched":0,"start":28493110,"end":28531062,"audio":false},{"filename":"/art/roster32/19.png","crunched":0,"start":28531062,"end":28569781,"audio":false},{"filename":"/art/roster32/20.png","crunched":0,"start":28569781,"end":28602440,"audio":false},{"filename":"/art/roster32/21.png","crunched":0,"start":28602440,"end":28641185,"audio":false},{"filename":"/art/roster32/22.png","crunched":0,"start":28641185,"end":28687630,"audio":false},{"filename":"/art/roster32/23.png","crunched":0,"start":28687630,"end":28723243,"audio":false},{"filename":"/art/roster32/24.png","crunched":0,"start":28723243,"end":28756682,"audio":false},{"filename":"/art/roster32/25.png","crunched":0,"start":28756682,"end":28794518,"audio":false},{"filename":"/art/roster32/26.png","crunched":0,"start":28794518,"end":28828889,"audio":false},{"filename":"/art/roster32/27.png","crunched":0,"start":28828889,"end":28871448,"audio":false},{"filename":"/art/roster32/28.png","crunched":0,"start":28871448,"end":28910368,"audio":false},{"filename":"/art/roster32/29.png","crunched":0,"start":28910368,"end":28942791,"audio":false},{"filename":"/art/roster32/30.png","crunched":0,"start":28942791,"end":28981374,"audio":false},{"filename":"/art/roster32/31.png","crunched":0,"start":28981374,"end":29020314,"audio":false},{"filename":"/art/roster32/32.png","crunched":0,"start":29020314,"end":29051829,"audio":false},{"filename":"/art/roster32/33.png","crunched":0,"start":29051829,"end":29091004,"audio":false},{"filename":"/art/roster32/34.png","crunched":0,"start":29091004,"end":29127819,"audio":false},{"filename":"/art/roster32/35.png","crunched":0,"start":29127819,"end":29165823,"audio":false},{"filename":"/art/roster32/36.png","crunched":0,"start":29165823,"end":29203934,"audio":false},{"filename":"/art/roster32/37.png","crunched":0,"start":29203934,"end":29244964,"audio":false},{"filename":"/art/roster32/38.png","crunched":0,"start":29244964,"end":29284055,"audio":false},{"filename":"/art/roster32/39.png","crunched":0,"start":29284055,"end":29322883,"audio":false},{"filename":"/art/roster32/40.png","crunched":0,"start":29322883,"end":29361012,"audio":false},{"filename":"/art/roster32/41.png","crunched":0,"start":29361012,"end":29402661,"audio":false},{"filename":"/art/roster32/42.png","crunched":0,"start":29402661,"end":29436973,"audio":false},{"filename":"/art/roster32/43.png","crunched":0,"start":29436973,"end":29474529,"audio":false},{"filename":"/art/roster32/44.png","crunched":0,"start":29474529,"end":29513489,"audio":false},{"filename":"/art/roster32/45.png","crunched":0,"start":29513489,"end":29548644,"audio":false},{"filename":"/art/roster32/46.png","crunched":0,"start":29548644,"end":29584190,"audio":false},{"filename":"/art/roster32/47.png","crunched":0,"start":29584190,"end":29619363,"audio":false},{"filename":"/art/roster32/48.png","crunched":0,"start":29619363,"end":29657932,"audio":false},{"filename":"/art/roster32/49.png","crunched":0,"start":29657932,"end":29695727,"audio":false},{"filename":"/art/roster32/50.png","crunched":0,"start":29695727,"end":29736483,"audio":false},{"filename":"/art/roster32/51.png","crunched":0,"start":29736483,"end":29780766,"audio":false},{"filename":"/art/roster32/52.png","crunched":0,"start":29780766,"end":29818028,"audio":false},{"filename":"/art/roster32/53.png","crunched":0,"start":29818028,"end":29852665,"audio":false},{"filename":"/art/roster32/54.png","crunched":0,"start":29852665,"end":29886556,"audio":false},{"filename":"/art/roster32/55.png","crunched":0,"start":29886556,"end":29925761,"audio":false},{"filename":"/art/roster32/56.png","crunched":0,"start":29925761,"end":29965407,"audio":false},{"filename":"/art/roster32/57.png","crunched":0,"start":29965407,"end":30007609,"audio":false},{"filename":"/art/roster32/58.png","crunched":0,"start":30007609,"end":30043288,"audio":false},{"filename":"/art/roster32/59.png","crunched":0,"start":30043288,"end":30080881,"audio":false},{"filename":"/art/roster32/60.png","crunched":0,"start":30080881,"end":30122502,"audio":false},{"filename":"/art/roster32/61.png","crunched":0,"start":30122502,"end":30159656,"audio":false},{"filename":"/art/roster32/62.png","crunched":0,"start":30159656,"end":30199508,"audio":false},{"filename":"/art/roster32/63.png","crunched":0,"start":30199508,"end":30234437,"audio":false},{"filename":"/art/roster32/64.png","crunched":0,"start":30234437,"end":30273635,"audio":false},{"filename":"/art/roster32/65.png","crunched":0,"start":30273635,"end":30314390,"audio":false},{"filename":"/art/roster32/66.png","crunched":0,"start":30314390,"end":30360420,"audio":false},{"filename":"/art/roster32/67.png","crunched":0,"start":30360420,"end":30394734,"audio":false},{"filename":"/art/roster32/68.png","crunched":0,"start":30394734,"end":30438639,"audio":false},{"filename":"/art/roster32/69.png","crunched":0,"start":30438639,"end":30478130,"audio":false},{"filename":"/art/roster32/70.png","crunched":0,"start":30478130,"end":30518084,"audio":false},{"filename":"/art/roster32/71.png","crunched":0,"start":30518084,"end":30560004,"audio":false},{"filename":"/art/roster32/72.png","crunched":0,"start":30560004,"end":30598288,"audio":false},{"filename":"/art/roster32/73.png","crunched":0,"start":30598288,"end":30641590,"audio":false},{"filename":"/art/roster32/74.png","crunched":0,"start":30641590,"end":30683115,"audio":false},{"filename":"/art/roster32/75.png","crunched":0,"start":30683115,"end":30718944,"audio":false},{"filename":"/art/roster32/76.png","crunched":0,"start":30718944,"end":30754768,"audio":false},{"filename":"/art/roster32/Layout.txt","crunched":0,"start":30754768,"end":30755436,"audio":false},{"filename":"/art/siege/Duel.png","crunched":0,"start":30755436,"end":31126788,"audio":false},{"filename":"/art/siege/Parry.png","crunched":0,"start":31126788,"end":33818099,"audio":false},{"filename":"/art/siege/Siege.png","crunched":0,"start":33818099,"end":34124580,"audio":false},{"filename":"/art/siege/cast/Clan-axeman.png","crunched":0,"start":34124580,"end":34125329,"audio":false},{"filename":"/art/siege/cast/Clan-spearman.png","crunched":0,"start":34125329,"end":34126043,"audio":false},{"filename":"/art/siege/cast/Ealhstan.png","crunched":0,"start":34126043,"end":34126714,"audio":false},{"filename":"/art/siege/cast/Freawyn-bow.png","crunched":0,"start":34126714,"end":34127444,"audio":false},{"filename":"/art/siege/cast/Freawyn-lunge.png","crunched":0,"start":34127444,"end":34128163,"audio":false},{"filename":"/art/siege/cast/Garmund.png","crunched":0,"start":34128163,"end":34128906,"audio":false},{"filename":"/art/siege/cast/Hama-charge.png","crunched":0,"start":34128906,"end":34129716,"audio":false},{"filename":"/art/siege/cast/Hama-guard.png","crunched":0,"start":34129716,"end":34130493,"audio":false},{"filename":"/art/siege/cast/Osric.png","crunched":0,"start":34130493,"end":34131209,"audio":false},{"filename":"/art/siege/duels/01-strike-strike.png","crunched":0,"start":34131209,"end":34882249,"audio":false},{"filename":"/art/siege/duels/02-strike-guard.png","crunched":0,"start":34882249,"end":35554942,"audio":false},{"filename":"/art/siege/duels/03-strike-feint.png","crunched":0,"start":35554942,"end":36213805,"audio":false},{"filename":"/art/siege/duels/04-guard-strike.png","crunched":0,"start":36213805,"end":36894904,"audio":false},{"filename":"/art/siege/duels/05-guard-guard.png","crunched":0,"start":36894904,"end":37523703,"audio":false},{"filename":"/art/siege/duels/06-guard-feint.png","crunched":0,"start":37523703,"end":38165651,"audio":false},{"filename":"/art/siege/duels/07-feint-strike.png","crunched":0,"start":38165651,"end":38788920,"audio":false},{"filename":"/art/siege/duels/08-feint-guard.png","crunched":0,"start":38788920,"end":39441263,"audio":false},{"filename":"/art/siege/duels/09-feint-feint.png","crunched":0,"start":39441263,"end":40032827,"audio":false},{"filename":"/art/siege/duels/10-critical-hit.png","crunched":0,"start":40032827,"end":40822528,"audio":false},{"filename":"/art/siege/duels/11-disarm.png","crunched":0,"start":40822528,"end":41522333,"audio":false},{"filename":"/art/siege/duels/12-killing-blow.png","crunched":0,"start":41522333,"end":42147415,"audio":false},{"filename":"/art/siege/duels/outcomes.json","crunched":0,"start":42147415,"end":42150043,"audio":false},{"filename":"/art/siege/icons/blade.png","crunched":0,"start":42150043,"end":42151140,"audio":false},{"filename":"/art/siege/icons/book.png","crunched":0,"start":42151140,"end":42153191,"audio":false},{"filename":"/art/siege/icons/crest.png","crunched":0,"start":42153191,"end":42154846,"audio":false},{"filename":"/art/siege/icons/door.png","crunched":0,"start":42154846,"end":42157141,"audio":false},{"filename":"/art/siege/icons/knife.png","crunched":0,"start":42157141,"end":42158167,"audio":false},{"filename":"/art/siege/icons/scroll.png","crunched":0,"start":42158167,"end":42159523,"audio":false},{"filename":"/art/siege/menu-focus.png","crunched":0,"start":42159523,"end":42170386,"audio":false},{"filename":"/art/splash/igs_logo.png","crunched":0,"start":42170386,"end":42406146,"audio":false},{"filename":"/art/splash/planets.jpg","crunched":0,"start":42406146,"end":42756795,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":42756795,"end":42759899,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":42759899,"end":42761099,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":42761099,"end":42773757,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":42773757,"end":42790590,"audio":false},{"filename":"/art/tiles32/keep.png","crunched":0,"start":42790590,"end":42792553,"audio":false},{"filename":"/art/tiles32/keep32.png","crunched":0,"start":42792553,"end":42855857,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":42855857,"end":43124149,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":43124149,"end":43124517,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":43124517,"end":43125454,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":43125454,"end":43126084,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":43126084,"end":43127452,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":43127452,"end":43270821,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":43270821,"end":43278929,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":43278929,"end":43287144,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":43287144,"end":43295280,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":43295280,"end":43303587,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":43303587,"end":43311793,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":43311793,"end":43318827,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":43318827,"end":43327358,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":43327358,"end":43334941,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":43334941,"end":43341330,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":43341330,"end":43348232,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":43348232,"end":43358639,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":43358639,"end":43366433,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":43366433,"end":43375574,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":43375574,"end":43383752,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":43383752,"end":43392141,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":43392141,"end":43400097,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":43400097,"end":43407875,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":43407875,"end":43415759,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":43415759,"end":43423224,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":43423224,"end":43430137,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":43430137,"end":43438207,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":43438207,"end":43447979,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":43447979,"end":43457176,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":43457176,"end":43479023,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":43479023,"end":43488685,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":43488685,"end":43498254,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":43498254,"end":43516610,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":43516610,"end":43526212,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":43526212,"end":43537989,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":43537989,"end":43549552,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":43549552,"end":43565791,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":43565791,"end":43576046,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":43576046,"end":43588984,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":43588984,"end":43600477,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":43600477,"end":43609902,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":43609902,"end":43629268,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":43629268,"end":43641658,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":43641658,"end":43662696,"audio":true},{"filename":"/conf.lua","crunched":0,"start":43662696,"end":43663112,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":43663112,"end":43664487,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":43664487,"end":43668158,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":43668158,"end":43676872,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":43676872,"end":43677120,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":43677120,"end":43679038,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":43679038,"end":43679866,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":43679866,"end":43682689,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":43682689,"end":43683256,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":43683256,"end":43684651,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":43684651,"end":43687426,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":43687426,"end":43696229,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":43696229,"end":43699610,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":43699610,"end":43702696,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":43702696,"end":43704192,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":43704192,"end":43706342,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":43706342,"end":43710283,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":43710283,"end":43710892,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":43710892,"end":43715663,"audio":false},{"filename":"/data/roster32.lua","crunched":0,"start":43715663,"end":43718733,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":43718733,"end":43734565,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":43734565,"end":43754075,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":43754075,"end":43755478,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":43755478,"end":43775692,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":43775692,"end":43777702,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":43777702,"end":43796966,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":43796966,"end":43818181,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":43818181,"end":43821544,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":43821544,"end":43822459,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":43822459,"end":43823209,"audio":false},{"filename":"/main.lua","crunched":0,"start":43823209,"end":43870821,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":43870821,"end":43871767,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":43871767,"end":43874098,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":43874098,"end":43908597,"audio":false},{"filename":"/maps/prologue_camp.lua","crunched":0,"start":43908597,"end":43909420,"audio":false},{"filename":"/maps/prologue_croft.lua","crunched":0,"start":43909420,"end":43910358,"audio":false},{"filename":"/maps/prologue_gate.lua","crunched":0,"start":43910358,"end":43911456,"audio":false},{"filename":"/maps/prologue_inn.lua","crunched":0,"start":43911456,"end":43913925,"audio":false},{"filename":"/maps/prologue_inn_up.lua","crunched":0,"start":43913925,"end":43915253,"audio":false},{"filename":"/maps/prologue_road.lua","crunched":0,"start":43915253,"end":43916592,"audio":false},{"filename":"/maps/room32.lua","crunched":0,"start":43916592,"end":43918462,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":43918462,"end":43919852,"audio":false},{"filename":"/maps/tabletop.lua","crunched":0,"start":43919852,"end":43920785,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":43920785,"end":43921912,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":43921912,"end":43924119,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":43924119,"end":43924411,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":43924411,"end":43940189,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":43940189,"end":44001933,"audio":false},{"filename":"/modes/prologue.lua","crunched":0,"start":44001933,"end":44047295,"audio":false},{"filename":"/modes/room32.lua","crunched":0,"start":44047295,"end":44047710,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":44047710,"end":44053902,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":44053902,"end":44072144,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":44072144,"end":44075436,"audio":false},{"filename":"/src/backdrop.lua","crunched":0,"start":44075436,"end":44079008,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":44079008,"end":44136477,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":44136477,"end":44144536,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":44144536,"end":44154160,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":44154160,"end":44170213,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":44170213,"end":44202840,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":44202840,"end":44204362,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":44204362,"end":44222902,"audio":false},{"filename":"/src/intro.lua","crunched":0,"start":44222902,"end":44227234,"audio":false},{"filename":"/src/music.lua","crunched":0,"start":44227234,"end":44230173,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":44230173,"end":44232942,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":44232942,"end":44236723,"audio":false},{"filename":"/src/playtest.lua","crunched":0,"start":44236723,"end":44248227,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":44248227,"end":44266005,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":44266005,"end":44400454,"audio":false},{"filename":"/src/render/hd.lua","crunched":0,"start":44400454,"end":44409821,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":44409821,"end":44437451,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":44437451,"end":44459519,"audio":false},{"filename":"/src/render/siege.lua","crunched":0,"start":44459519,"end":44503383,"audio":false},{"filename":"/src/render/titlehd.lua","crunched":0,"start":44503383,"end":44509270,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":44509270,"end":44526192,"audio":false},{"filename":"/src/render/wartable.lua","crunched":0,"start":44526192,"end":44545812,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":44545812,"end":44603201,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":44603201,"end":44604282,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":44604282,"end":44615238,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":44615238,"end":44654258,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":44654258,"end":44661122,"audio":false},{"filename":"/src/splash.lua","crunched":0,"start":44661122,"end":44664095,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":44664095,"end":44667346,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":44667346,"end":44677494,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":44677494,"end":44680498,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":44680498,"end":44689038,"audio":false},{"filename":"/tests/bot.lua","crunched":0,"start":44689038,"end":44700117,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":44700117,"end":44700519,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":44700519,"end":44810367,"audio":false},{"filename":"/tests/smoke.lua","crunched":0,"start":44810367,"end":44815469,"audio":false}]});

})();
