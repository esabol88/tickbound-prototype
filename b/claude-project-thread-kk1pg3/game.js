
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
      Module['FS_createPath']('/art', 'env32', true, true);
      Module['FS_createPath']('/art/env32', 'Examples', true, true);
      Module['FS_createPath']('/art', 'folk16', true, true);
      Module['FS_createPath']('/art', 'fonts', true, true);
      Module['FS_createPath']('/art', 'hero', true, true);
      Module['FS_createPath']('/art', 'intro', true, true);
      Module['FS_createPath']('/art', 'music', true, true);
      Module['FS_createPath']('/art', 'people16', true, true);
      Module['FS_createPath']('/art', 'roster32', true, true);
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
  loadPackage({"package_uuid":"cba91ca5-1637-4b16-88c1-6907776ef428","remote_package_size":28512494,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/env32/CryptAndCastle.png","crunched":0,"start":10711,"end":109131,"audio":false},{"filename":"/art/env32/Examples/Hall.csv","crunched":0,"start":109131,"end":109588,"audio":false},{"filename":"/art/env32/Examples/Hall.png","crunched":0,"start":109588,"end":370990,"audio":false},{"filename":"/art/env32/Examples/Keep.csv","crunched":0,"start":370990,"end":371443,"audio":false},{"filename":"/art/env32/Examples/Light.png","crunched":0,"start":371443,"end":501284,"audio":false},{"filename":"/art/env32/Examples/Lit.png","crunched":0,"start":501284,"end":790770,"audio":false},{"filename":"/art/env32/Examples/Recessed-Keep.png","crunched":0,"start":790770,"end":1192388,"audio":false},{"filename":"/art/env32/Examples/Unlit.png","crunched":0,"start":1192388,"end":1491277,"audio":false},{"filename":"/art/env32/Examples/placements.json","crunched":0,"start":1491277,"end":1491491,"audio":false},{"filename":"/art/env32/Flagstones.png","crunched":0,"start":1491491,"end":1515477,"audio":false},{"filename":"/art/env32/Furnishings.png","crunched":0,"start":1515477,"end":1745154,"audio":false},{"filename":"/art/env32/Furniture.csv","crunched":0,"start":1745154,"end":1745503,"audio":false},{"filename":"/art/env32/Index.csv","crunched":0,"start":1745503,"end":1769590,"audio":false},{"filename":"/art/env32/Keep.png","crunched":0,"start":1769590,"end":1779378,"audio":false},{"filename":"/art/env32/Pass.png","crunched":0,"start":1779378,"end":1798261,"audio":false},{"filename":"/art/env32/README.txt","crunched":0,"start":1798261,"end":1799451,"audio":false},{"filename":"/art/env32/Stairs32-README.txt","crunched":0,"start":1799451,"end":1799670,"audio":false},{"filename":"/art/env32/Stairs32.png","crunched":0,"start":1799670,"end":1813277,"audio":false},{"filename":"/art/env32/Walls.png","crunched":0,"start":1813277,"end":2081676,"audio":false},{"filename":"/art/env32/Wear.png","crunched":0,"start":2081676,"end":2082024,"audio":false},{"filename":"/art/env32/Weathering.png","crunched":0,"start":2082024,"end":2096283,"audio":false},{"filename":"/art/env32/World.png","crunched":0,"start":2096283,"end":2506356,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":2506356,"end":2507936,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":2507936,"end":2509552,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":2509552,"end":2511148,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":2511148,"end":2566404,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":2566404,"end":2570756,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":2570756,"end":2625104,"audio":false},{"filename":"/art/fonts/Cinzel-Bold.ttf","crunched":0,"start":2625104,"end":2693872,"audio":false},{"filename":"/art/fonts/Cinzel-OFL.txt","crunched":0,"start":2693872,"end":2698255,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":2698255,"end":2698933,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":2698933,"end":2701239,"audio":false},{"filename":"/art/hero/captain32.png","crunched":0,"start":2701239,"end":2719674,"audio":false},{"filename":"/art/intro/intro.ogv","crunched":0,"start":2719674,"end":21253351,"audio":false},{"filename":"/art/intro/last.jpg","crunched":0,"start":21253351,"end":21580673,"audio":false},{"filename":"/art/intro/menu.jpg","crunched":0,"start":21580673,"end":21900999,"audio":false},{"filename":"/art/music/ascent.ogg","crunched":0,"start":21900999,"end":22546966,"audio":true},{"filename":"/art/music/title_loop.ogg","crunched":0,"start":22546966,"end":23153484,"audio":true},{"filename":"/art/people16/aldo.png","crunched":0,"start":23153484,"end":23155440,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":23155440,"end":23157384,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":23157384,"end":23159370,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":23159370,"end":23161384,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":23161384,"end":23163047,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":23163047,"end":23164946,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":23164946,"end":23166802,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":23166802,"end":23168775,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":23168775,"end":23170784,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":23170784,"end":23172709,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":23172709,"end":23174536,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":23174536,"end":23176193,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":23176193,"end":23178328,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":23178328,"end":23179650,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":23179650,"end":23181560,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":23181560,"end":23183543,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":23183543,"end":23185305,"audio":false},{"filename":"/art/roster32/04.png","crunched":0,"start":23185305,"end":23221454,"audio":false},{"filename":"/art/roster32/05.png","crunched":0,"start":23221454,"end":23260185,"audio":false},{"filename":"/art/roster32/06.png","crunched":0,"start":23260185,"end":23296026,"audio":false},{"filename":"/art/roster32/07.png","crunched":0,"start":23296026,"end":23337659,"audio":false},{"filename":"/art/roster32/08.png","crunched":0,"start":23337659,"end":23373401,"audio":false},{"filename":"/art/roster32/09.png","crunched":0,"start":23373401,"end":23415723,"audio":false},{"filename":"/art/roster32/10.png","crunched":0,"start":23415723,"end":23448858,"audio":false},{"filename":"/art/roster32/11.png","crunched":0,"start":23448858,"end":23486755,"audio":false},{"filename":"/art/roster32/12.png","crunched":0,"start":23486755,"end":23521497,"audio":false},{"filename":"/art/roster32/13.png","crunched":0,"start":23521497,"end":23557262,"audio":false},{"filename":"/art/roster32/14.png","crunched":0,"start":23557262,"end":23593568,"audio":false},{"filename":"/art/roster32/15.png","crunched":0,"start":23593568,"end":23637908,"audio":false},{"filename":"/art/roster32/16.png","crunched":0,"start":23637908,"end":23674772,"audio":false},{"filename":"/art/roster32/17.png","crunched":0,"start":23674772,"end":23715930,"audio":false},{"filename":"/art/roster32/18.png","crunched":0,"start":23715930,"end":23753882,"audio":false},{"filename":"/art/roster32/19.png","crunched":0,"start":23753882,"end":23792601,"audio":false},{"filename":"/art/roster32/20.png","crunched":0,"start":23792601,"end":23825260,"audio":false},{"filename":"/art/roster32/21.png","crunched":0,"start":23825260,"end":23864005,"audio":false},{"filename":"/art/roster32/22.png","crunched":0,"start":23864005,"end":23910450,"audio":false},{"filename":"/art/roster32/23.png","crunched":0,"start":23910450,"end":23946063,"audio":false},{"filename":"/art/roster32/24.png","crunched":0,"start":23946063,"end":23979502,"audio":false},{"filename":"/art/roster32/25.png","crunched":0,"start":23979502,"end":24017338,"audio":false},{"filename":"/art/roster32/26.png","crunched":0,"start":24017338,"end":24051709,"audio":false},{"filename":"/art/roster32/27.png","crunched":0,"start":24051709,"end":24094268,"audio":false},{"filename":"/art/roster32/28.png","crunched":0,"start":24094268,"end":24133188,"audio":false},{"filename":"/art/roster32/29.png","crunched":0,"start":24133188,"end":24165611,"audio":false},{"filename":"/art/roster32/30.png","crunched":0,"start":24165611,"end":24204194,"audio":false},{"filename":"/art/roster32/31.png","crunched":0,"start":24204194,"end":24243134,"audio":false},{"filename":"/art/roster32/32.png","crunched":0,"start":24243134,"end":24274649,"audio":false},{"filename":"/art/roster32/33.png","crunched":0,"start":24274649,"end":24313824,"audio":false},{"filename":"/art/roster32/34.png","crunched":0,"start":24313824,"end":24350639,"audio":false},{"filename":"/art/roster32/35.png","crunched":0,"start":24350639,"end":24388643,"audio":false},{"filename":"/art/roster32/36.png","crunched":0,"start":24388643,"end":24426754,"audio":false},{"filename":"/art/roster32/37.png","crunched":0,"start":24426754,"end":24467784,"audio":false},{"filename":"/art/roster32/38.png","crunched":0,"start":24467784,"end":24506875,"audio":false},{"filename":"/art/roster32/39.png","crunched":0,"start":24506875,"end":24545703,"audio":false},{"filename":"/art/roster32/40.png","crunched":0,"start":24545703,"end":24583832,"audio":false},{"filename":"/art/roster32/41.png","crunched":0,"start":24583832,"end":24625481,"audio":false},{"filename":"/art/roster32/42.png","crunched":0,"start":24625481,"end":24659793,"audio":false},{"filename":"/art/roster32/43.png","crunched":0,"start":24659793,"end":24697349,"audio":false},{"filename":"/art/roster32/44.png","crunched":0,"start":24697349,"end":24736309,"audio":false},{"filename":"/art/roster32/45.png","crunched":0,"start":24736309,"end":24771464,"audio":false},{"filename":"/art/roster32/46.png","crunched":0,"start":24771464,"end":24807010,"audio":false},{"filename":"/art/roster32/47.png","crunched":0,"start":24807010,"end":24842183,"audio":false},{"filename":"/art/roster32/48.png","crunched":0,"start":24842183,"end":24880752,"audio":false},{"filename":"/art/roster32/49.png","crunched":0,"start":24880752,"end":24918547,"audio":false},{"filename":"/art/roster32/50.png","crunched":0,"start":24918547,"end":24959303,"audio":false},{"filename":"/art/roster32/51.png","crunched":0,"start":24959303,"end":25003586,"audio":false},{"filename":"/art/roster32/52.png","crunched":0,"start":25003586,"end":25040848,"audio":false},{"filename":"/art/roster32/53.png","crunched":0,"start":25040848,"end":25075485,"audio":false},{"filename":"/art/roster32/54.png","crunched":0,"start":25075485,"end":25109376,"audio":false},{"filename":"/art/roster32/55.png","crunched":0,"start":25109376,"end":25148581,"audio":false},{"filename":"/art/roster32/56.png","crunched":0,"start":25148581,"end":25188227,"audio":false},{"filename":"/art/roster32/57.png","crunched":0,"start":25188227,"end":25230429,"audio":false},{"filename":"/art/roster32/58.png","crunched":0,"start":25230429,"end":25266108,"audio":false},{"filename":"/art/roster32/59.png","crunched":0,"start":25266108,"end":25303701,"audio":false},{"filename":"/art/roster32/60.png","crunched":0,"start":25303701,"end":25345322,"audio":false},{"filename":"/art/roster32/61.png","crunched":0,"start":25345322,"end":25382476,"audio":false},{"filename":"/art/roster32/62.png","crunched":0,"start":25382476,"end":25422328,"audio":false},{"filename":"/art/roster32/63.png","crunched":0,"start":25422328,"end":25457257,"audio":false},{"filename":"/art/roster32/64.png","crunched":0,"start":25457257,"end":25496455,"audio":false},{"filename":"/art/roster32/65.png","crunched":0,"start":25496455,"end":25537210,"audio":false},{"filename":"/art/roster32/66.png","crunched":0,"start":25537210,"end":25583240,"audio":false},{"filename":"/art/roster32/67.png","crunched":0,"start":25583240,"end":25617554,"audio":false},{"filename":"/art/roster32/68.png","crunched":0,"start":25617554,"end":25661459,"audio":false},{"filename":"/art/roster32/69.png","crunched":0,"start":25661459,"end":25700950,"audio":false},{"filename":"/art/roster32/70.png","crunched":0,"start":25700950,"end":25740904,"audio":false},{"filename":"/art/roster32/71.png","crunched":0,"start":25740904,"end":25782824,"audio":false},{"filename":"/art/roster32/72.png","crunched":0,"start":25782824,"end":25821108,"audio":false},{"filename":"/art/roster32/73.png","crunched":0,"start":25821108,"end":25864410,"audio":false},{"filename":"/art/roster32/74.png","crunched":0,"start":25864410,"end":25905935,"audio":false},{"filename":"/art/roster32/75.png","crunched":0,"start":25905935,"end":25941764,"audio":false},{"filename":"/art/roster32/76.png","crunched":0,"start":25941764,"end":25977588,"audio":false},{"filename":"/art/roster32/Layout.txt","crunched":0,"start":25977588,"end":25978256,"audio":false},{"filename":"/art/splash/igs_logo.png","crunched":0,"start":25978256,"end":26214016,"audio":false},{"filename":"/art/splash/planets.jpg","crunched":0,"start":26214016,"end":26564665,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":26564665,"end":26567769,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":26567769,"end":26568969,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":26568969,"end":26581627,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":26581627,"end":26598460,"audio":false},{"filename":"/art/tiles32/keep.png","crunched":0,"start":26598460,"end":26600423,"audio":false},{"filename":"/art/tiles32/keep32.png","crunched":0,"start":26600423,"end":26663727,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":26663727,"end":26932019,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":26932019,"end":26932387,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":26932387,"end":26933324,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":26933324,"end":26933954,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":26933954,"end":26935322,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":26935322,"end":27078691,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":27078691,"end":27086799,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":27086799,"end":27095014,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":27095014,"end":27103150,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":27103150,"end":27111457,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":27111457,"end":27119663,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":27119663,"end":27126697,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":27126697,"end":27135228,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":27135228,"end":27142811,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":27142811,"end":27149200,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":27149200,"end":27156102,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":27156102,"end":27166509,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":27166509,"end":27174303,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":27174303,"end":27183444,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":27183444,"end":27191622,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":27191622,"end":27200011,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":27200011,"end":27207967,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":27207967,"end":27215745,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":27215745,"end":27223629,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":27223629,"end":27231094,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":27231094,"end":27238007,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":27238007,"end":27246077,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":27246077,"end":27255849,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":27255849,"end":27265046,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":27265046,"end":27286893,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":27286893,"end":27296555,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":27296555,"end":27306124,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":27306124,"end":27324480,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":27324480,"end":27334082,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":27334082,"end":27345859,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":27345859,"end":27357422,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":27357422,"end":27373661,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":27373661,"end":27383916,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":27383916,"end":27396854,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":27396854,"end":27408347,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":27408347,"end":27417772,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":27417772,"end":27437138,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":27437138,"end":27449528,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":27449528,"end":27470566,"audio":true},{"filename":"/conf.lua","crunched":0,"start":27470566,"end":27470982,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":27470982,"end":27472357,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":27472357,"end":27476028,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":27476028,"end":27484742,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":27484742,"end":27484990,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":27484990,"end":27486869,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":27486869,"end":27487697,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":27487697,"end":27490520,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":27490520,"end":27491087,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":27491087,"end":27492482,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":27492482,"end":27495257,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":27495257,"end":27504060,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":27504060,"end":27507441,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":27507441,"end":27510527,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":27510527,"end":27512023,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":27512023,"end":27514173,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":27514173,"end":27517252,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":27517252,"end":27517861,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":27517861,"end":27522632,"audio":false},{"filename":"/data/roster32.lua","crunched":0,"start":27522632,"end":27525702,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":27525702,"end":27539856,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":27539856,"end":27559366,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":27559366,"end":27560769,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":27560769,"end":27580983,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":27580983,"end":27582993,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":27582993,"end":27601985,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":27601985,"end":27622918,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":27622918,"end":27626281,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":27626281,"end":27627202,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":27627202,"end":27627952,"audio":false},{"filename":"/main.lua","crunched":0,"start":27627952,"end":27673049,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":27673049,"end":27673995,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":27673995,"end":27676326,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":27676326,"end":27710825,"audio":false},{"filename":"/maps/prologue_camp.lua","crunched":0,"start":27710825,"end":27711648,"audio":false},{"filename":"/maps/prologue_croft.lua","crunched":0,"start":27711648,"end":27712586,"audio":false},{"filename":"/maps/prologue_gate.lua","crunched":0,"start":27712586,"end":27713684,"audio":false},{"filename":"/maps/prologue_inn.lua","crunched":0,"start":27713684,"end":27715059,"audio":false},{"filename":"/maps/prologue_road.lua","crunched":0,"start":27715059,"end":27716398,"audio":false},{"filename":"/maps/room32.lua","crunched":0,"start":27716398,"end":27718268,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":27718268,"end":27719658,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":27719658,"end":27720785,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":27720785,"end":27722992,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":27722992,"end":27723284,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":27723284,"end":27739062,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":27739062,"end":27800806,"audio":false},{"filename":"/modes/prologue.lua","crunched":0,"start":27800806,"end":27827942,"audio":false},{"filename":"/modes/room32.lua","crunched":0,"start":27827942,"end":27828357,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":27828357,"end":27834549,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":27834549,"end":27852706,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":27852706,"end":27855998,"audio":false},{"filename":"/src/backdrop.lua","crunched":0,"start":27855998,"end":27859570,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":27859570,"end":27916326,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":27916326,"end":27924385,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":27924385,"end":27934009,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":27934009,"end":27950062,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":27950062,"end":27982689,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":27982689,"end":27984211,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":27984211,"end":28002398,"audio":false},{"filename":"/src/intro.lua","crunched":0,"start":28002398,"end":28006730,"audio":false},{"filename":"/src/music.lua","crunched":0,"start":28006730,"end":28009669,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":28009669,"end":28012438,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":28012438,"end":28016219,"audio":false},{"filename":"/src/playtest.lua","crunched":0,"start":28016219,"end":28027681,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":28027681,"end":28045459,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":28045459,"end":28165893,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":28165893,"end":28194711,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":28194711,"end":28215747,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":28215747,"end":28232669,"audio":false},{"filename":"/src/render/wartable.lua","crunched":0,"start":28232669,"end":28252289,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":28252289,"end":28307560,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":28307560,"end":28308641,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":28308641,"end":28319597,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":28319597,"end":28358617,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":28358617,"end":28365481,"audio":false},{"filename":"/src/splash.lua","crunched":0,"start":28365481,"end":28368454,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":28368454,"end":28371705,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":28371705,"end":28381853,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":28381853,"end":28384857,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":28384857,"end":28393266,"audio":false},{"filename":"/tests/bot.lua","crunched":0,"start":28393266,"end":28404345,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":28404345,"end":28404747,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":28404747,"end":28507920,"audio":false},{"filename":"/tests/smoke.lua","crunched":0,"start":28507920,"end":28512494,"audio":false}]});

})();
