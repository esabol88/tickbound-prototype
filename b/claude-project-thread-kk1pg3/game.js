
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
  loadPackage({"package_uuid":"334e664b-42c2-4680-af59-9cbfdc06ac51","remote_package_size":28497957,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/env32/CryptAndCastle.png","crunched":0,"start":10711,"end":109131,"audio":false},{"filename":"/art/env32/Examples/Hall.csv","crunched":0,"start":109131,"end":109588,"audio":false},{"filename":"/art/env32/Examples/Hall.png","crunched":0,"start":109588,"end":370990,"audio":false},{"filename":"/art/env32/Examples/Keep.csv","crunched":0,"start":370990,"end":371443,"audio":false},{"filename":"/art/env32/Examples/Light.png","crunched":0,"start":371443,"end":501284,"audio":false},{"filename":"/art/env32/Examples/Lit.png","crunched":0,"start":501284,"end":790770,"audio":false},{"filename":"/art/env32/Examples/Recessed-Keep.png","crunched":0,"start":790770,"end":1192388,"audio":false},{"filename":"/art/env32/Examples/Unlit.png","crunched":0,"start":1192388,"end":1491277,"audio":false},{"filename":"/art/env32/Examples/placements.json","crunched":0,"start":1491277,"end":1491491,"audio":false},{"filename":"/art/env32/Flagstones.png","crunched":0,"start":1491491,"end":1515477,"audio":false},{"filename":"/art/env32/Furnishings.png","crunched":0,"start":1515477,"end":1745154,"audio":false},{"filename":"/art/env32/Furniture.csv","crunched":0,"start":1745154,"end":1745503,"audio":false},{"filename":"/art/env32/Index.csv","crunched":0,"start":1745503,"end":1769590,"audio":false},{"filename":"/art/env32/Keep.png","crunched":0,"start":1769590,"end":1779378,"audio":false},{"filename":"/art/env32/Pass.png","crunched":0,"start":1779378,"end":1798261,"audio":false},{"filename":"/art/env32/README.txt","crunched":0,"start":1798261,"end":1799451,"audio":false},{"filename":"/art/env32/Stairs32-README.txt","crunched":0,"start":1799451,"end":1799670,"audio":false},{"filename":"/art/env32/Stairs32.png","crunched":0,"start":1799670,"end":1813277,"audio":false},{"filename":"/art/env32/Walls.png","crunched":0,"start":1813277,"end":2081676,"audio":false},{"filename":"/art/env32/Wear.png","crunched":0,"start":2081676,"end":2082024,"audio":false},{"filename":"/art/env32/Weathering.png","crunched":0,"start":2082024,"end":2096283,"audio":false},{"filename":"/art/env32/World.png","crunched":0,"start":2096283,"end":2506356,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":2506356,"end":2507936,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":2507936,"end":2509552,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":2509552,"end":2511148,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":2511148,"end":2566404,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":2566404,"end":2570756,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":2570756,"end":2625104,"audio":false},{"filename":"/art/fonts/Cinzel-Bold.ttf","crunched":0,"start":2625104,"end":2693872,"audio":false},{"filename":"/art/fonts/Cinzel-OFL.txt","crunched":0,"start":2693872,"end":2698255,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":2698255,"end":2698933,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":2698933,"end":2701239,"audio":false},{"filename":"/art/hero/captain32.png","crunched":0,"start":2701239,"end":2719657,"audio":false},{"filename":"/art/intro/intro.ogv","crunched":0,"start":2719657,"end":21253334,"audio":false},{"filename":"/art/intro/last.jpg","crunched":0,"start":21253334,"end":21580656,"audio":false},{"filename":"/art/intro/menu.jpg","crunched":0,"start":21580656,"end":21900982,"audio":false},{"filename":"/art/music/ascent.ogg","crunched":0,"start":21900982,"end":22546949,"audio":true},{"filename":"/art/music/title_loop.ogg","crunched":0,"start":22546949,"end":23153467,"audio":true},{"filename":"/art/people16/aldo.png","crunched":0,"start":23153467,"end":23155423,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":23155423,"end":23157367,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":23157367,"end":23159353,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":23159353,"end":23161367,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":23161367,"end":23163030,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":23163030,"end":23164929,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":23164929,"end":23166785,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":23166785,"end":23168758,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":23168758,"end":23170767,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":23170767,"end":23172692,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":23172692,"end":23174519,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":23174519,"end":23176176,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":23176176,"end":23178311,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":23178311,"end":23179633,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":23179633,"end":23181543,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":23181543,"end":23183526,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":23183526,"end":23185288,"audio":false},{"filename":"/art/roster32/04.png","crunched":0,"start":23185288,"end":23221437,"audio":false},{"filename":"/art/roster32/05.png","crunched":0,"start":23221437,"end":23260168,"audio":false},{"filename":"/art/roster32/06.png","crunched":0,"start":23260168,"end":23296009,"audio":false},{"filename":"/art/roster32/07.png","crunched":0,"start":23296009,"end":23337642,"audio":false},{"filename":"/art/roster32/08.png","crunched":0,"start":23337642,"end":23373384,"audio":false},{"filename":"/art/roster32/09.png","crunched":0,"start":23373384,"end":23415706,"audio":false},{"filename":"/art/roster32/10.png","crunched":0,"start":23415706,"end":23448841,"audio":false},{"filename":"/art/roster32/11.png","crunched":0,"start":23448841,"end":23486738,"audio":false},{"filename":"/art/roster32/12.png","crunched":0,"start":23486738,"end":23521480,"audio":false},{"filename":"/art/roster32/13.png","crunched":0,"start":23521480,"end":23557245,"audio":false},{"filename":"/art/roster32/14.png","crunched":0,"start":23557245,"end":23593551,"audio":false},{"filename":"/art/roster32/15.png","crunched":0,"start":23593551,"end":23637891,"audio":false},{"filename":"/art/roster32/16.png","crunched":0,"start":23637891,"end":23674755,"audio":false},{"filename":"/art/roster32/17.png","crunched":0,"start":23674755,"end":23715913,"audio":false},{"filename":"/art/roster32/18.png","crunched":0,"start":23715913,"end":23753865,"audio":false},{"filename":"/art/roster32/19.png","crunched":0,"start":23753865,"end":23792584,"audio":false},{"filename":"/art/roster32/20.png","crunched":0,"start":23792584,"end":23825243,"audio":false},{"filename":"/art/roster32/21.png","crunched":0,"start":23825243,"end":23863988,"audio":false},{"filename":"/art/roster32/22.png","crunched":0,"start":23863988,"end":23910433,"audio":false},{"filename":"/art/roster32/23.png","crunched":0,"start":23910433,"end":23946046,"audio":false},{"filename":"/art/roster32/24.png","crunched":0,"start":23946046,"end":23979485,"audio":false},{"filename":"/art/roster32/25.png","crunched":0,"start":23979485,"end":24017321,"audio":false},{"filename":"/art/roster32/26.png","crunched":0,"start":24017321,"end":24051692,"audio":false},{"filename":"/art/roster32/27.png","crunched":0,"start":24051692,"end":24094251,"audio":false},{"filename":"/art/roster32/28.png","crunched":0,"start":24094251,"end":24133171,"audio":false},{"filename":"/art/roster32/29.png","crunched":0,"start":24133171,"end":24165594,"audio":false},{"filename":"/art/roster32/30.png","crunched":0,"start":24165594,"end":24204177,"audio":false},{"filename":"/art/roster32/31.png","crunched":0,"start":24204177,"end":24243117,"audio":false},{"filename":"/art/roster32/32.png","crunched":0,"start":24243117,"end":24274632,"audio":false},{"filename":"/art/roster32/33.png","crunched":0,"start":24274632,"end":24313807,"audio":false},{"filename":"/art/roster32/34.png","crunched":0,"start":24313807,"end":24350622,"audio":false},{"filename":"/art/roster32/35.png","crunched":0,"start":24350622,"end":24388626,"audio":false},{"filename":"/art/roster32/36.png","crunched":0,"start":24388626,"end":24426737,"audio":false},{"filename":"/art/roster32/37.png","crunched":0,"start":24426737,"end":24467767,"audio":false},{"filename":"/art/roster32/38.png","crunched":0,"start":24467767,"end":24506858,"audio":false},{"filename":"/art/roster32/39.png","crunched":0,"start":24506858,"end":24545686,"audio":false},{"filename":"/art/roster32/40.png","crunched":0,"start":24545686,"end":24583815,"audio":false},{"filename":"/art/roster32/41.png","crunched":0,"start":24583815,"end":24625464,"audio":false},{"filename":"/art/roster32/42.png","crunched":0,"start":24625464,"end":24659776,"audio":false},{"filename":"/art/roster32/43.png","crunched":0,"start":24659776,"end":24697332,"audio":false},{"filename":"/art/roster32/44.png","crunched":0,"start":24697332,"end":24736292,"audio":false},{"filename":"/art/roster32/45.png","crunched":0,"start":24736292,"end":24771447,"audio":false},{"filename":"/art/roster32/46.png","crunched":0,"start":24771447,"end":24806993,"audio":false},{"filename":"/art/roster32/47.png","crunched":0,"start":24806993,"end":24842166,"audio":false},{"filename":"/art/roster32/48.png","crunched":0,"start":24842166,"end":24880735,"audio":false},{"filename":"/art/roster32/49.png","crunched":0,"start":24880735,"end":24918530,"audio":false},{"filename":"/art/roster32/50.png","crunched":0,"start":24918530,"end":24959286,"audio":false},{"filename":"/art/roster32/51.png","crunched":0,"start":24959286,"end":25003569,"audio":false},{"filename":"/art/roster32/52.png","crunched":0,"start":25003569,"end":25040831,"audio":false},{"filename":"/art/roster32/53.png","crunched":0,"start":25040831,"end":25075468,"audio":false},{"filename":"/art/roster32/54.png","crunched":0,"start":25075468,"end":25109359,"audio":false},{"filename":"/art/roster32/55.png","crunched":0,"start":25109359,"end":25148564,"audio":false},{"filename":"/art/roster32/56.png","crunched":0,"start":25148564,"end":25188210,"audio":false},{"filename":"/art/roster32/57.png","crunched":0,"start":25188210,"end":25230412,"audio":false},{"filename":"/art/roster32/58.png","crunched":0,"start":25230412,"end":25266091,"audio":false},{"filename":"/art/roster32/59.png","crunched":0,"start":25266091,"end":25303684,"audio":false},{"filename":"/art/roster32/60.png","crunched":0,"start":25303684,"end":25345305,"audio":false},{"filename":"/art/roster32/61.png","crunched":0,"start":25345305,"end":25382459,"audio":false},{"filename":"/art/roster32/62.png","crunched":0,"start":25382459,"end":25422311,"audio":false},{"filename":"/art/roster32/63.png","crunched":0,"start":25422311,"end":25457240,"audio":false},{"filename":"/art/roster32/64.png","crunched":0,"start":25457240,"end":25496438,"audio":false},{"filename":"/art/roster32/65.png","crunched":0,"start":25496438,"end":25537193,"audio":false},{"filename":"/art/roster32/66.png","crunched":0,"start":25537193,"end":25583223,"audio":false},{"filename":"/art/roster32/67.png","crunched":0,"start":25583223,"end":25617537,"audio":false},{"filename":"/art/roster32/68.png","crunched":0,"start":25617537,"end":25661442,"audio":false},{"filename":"/art/roster32/69.png","crunched":0,"start":25661442,"end":25700933,"audio":false},{"filename":"/art/roster32/70.png","crunched":0,"start":25700933,"end":25740887,"audio":false},{"filename":"/art/roster32/71.png","crunched":0,"start":25740887,"end":25782807,"audio":false},{"filename":"/art/roster32/72.png","crunched":0,"start":25782807,"end":25821091,"audio":false},{"filename":"/art/roster32/73.png","crunched":0,"start":25821091,"end":25864393,"audio":false},{"filename":"/art/roster32/74.png","crunched":0,"start":25864393,"end":25905918,"audio":false},{"filename":"/art/roster32/75.png","crunched":0,"start":25905918,"end":25941747,"audio":false},{"filename":"/art/roster32/76.png","crunched":0,"start":25941747,"end":25977571,"audio":false},{"filename":"/art/roster32/Layout.txt","crunched":0,"start":25977571,"end":25978239,"audio":false},{"filename":"/art/splash/igs_logo.png","crunched":0,"start":25978239,"end":26213999,"audio":false},{"filename":"/art/splash/planets.jpg","crunched":0,"start":26213999,"end":26564648,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":26564648,"end":26567752,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":26567752,"end":26568952,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":26568952,"end":26581610,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":26581610,"end":26598443,"audio":false},{"filename":"/art/tiles32/keep.png","crunched":0,"start":26598443,"end":26600406,"audio":false},{"filename":"/art/tiles32/keep32.png","crunched":0,"start":26600406,"end":26663710,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":26663710,"end":26932002,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":26932002,"end":26932370,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":26932370,"end":26933307,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":26933307,"end":26933937,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":26933937,"end":26935305,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":26935305,"end":27078674,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":27078674,"end":27086782,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":27086782,"end":27094997,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":27094997,"end":27103133,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":27103133,"end":27111440,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":27111440,"end":27119646,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":27119646,"end":27126680,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":27126680,"end":27135211,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":27135211,"end":27142794,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":27142794,"end":27149183,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":27149183,"end":27156085,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":27156085,"end":27166492,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":27166492,"end":27174286,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":27174286,"end":27183427,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":27183427,"end":27191605,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":27191605,"end":27199994,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":27199994,"end":27207950,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":27207950,"end":27215728,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":27215728,"end":27223612,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":27223612,"end":27231077,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":27231077,"end":27237990,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":27237990,"end":27246060,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":27246060,"end":27255832,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":27255832,"end":27265029,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":27265029,"end":27286876,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":27286876,"end":27296538,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":27296538,"end":27306107,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":27306107,"end":27324463,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":27324463,"end":27334065,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":27334065,"end":27345842,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":27345842,"end":27357405,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":27357405,"end":27373644,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":27373644,"end":27383899,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":27383899,"end":27396837,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":27396837,"end":27408330,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":27408330,"end":27417755,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":27417755,"end":27437121,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":27437121,"end":27449511,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":27449511,"end":27470549,"audio":true},{"filename":"/conf.lua","crunched":0,"start":27470549,"end":27470965,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":27470965,"end":27472340,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":27472340,"end":27476011,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":27476011,"end":27484725,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":27484725,"end":27484973,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":27484973,"end":27486852,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":27486852,"end":27487680,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":27487680,"end":27490503,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":27490503,"end":27491070,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":27491070,"end":27492465,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":27492465,"end":27495240,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":27495240,"end":27504043,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":27504043,"end":27507424,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":27507424,"end":27510510,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":27510510,"end":27512006,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":27512006,"end":27514156,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":27514156,"end":27517235,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":27517235,"end":27517844,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":27517844,"end":27522615,"audio":false},{"filename":"/data/roster32.lua","crunched":0,"start":27522615,"end":27525685,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":27525685,"end":27539839,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":27539839,"end":27559349,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":27559349,"end":27560752,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":27560752,"end":27580966,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":27580966,"end":27582976,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":27582976,"end":27601968,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":27601968,"end":27622901,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":27622901,"end":27626264,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":27626264,"end":27627185,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":27627185,"end":27627935,"audio":false},{"filename":"/main.lua","crunched":0,"start":27627935,"end":27671608,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":27671608,"end":27672554,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":27672554,"end":27674885,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":27674885,"end":27709384,"audio":false},{"filename":"/maps/prologue_camp.lua","crunched":0,"start":27709384,"end":27710207,"audio":false},{"filename":"/maps/prologue_croft.lua","crunched":0,"start":27710207,"end":27711145,"audio":false},{"filename":"/maps/prologue_gate.lua","crunched":0,"start":27711145,"end":27712243,"audio":false},{"filename":"/maps/prologue_inn.lua","crunched":0,"start":27712243,"end":27713618,"audio":false},{"filename":"/maps/prologue_road.lua","crunched":0,"start":27713618,"end":27714957,"audio":false},{"filename":"/maps/room32.lua","crunched":0,"start":27714957,"end":27716827,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":27716827,"end":27718217,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":27718217,"end":27719344,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":27719344,"end":27721551,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":27721551,"end":27721843,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":27721843,"end":27737621,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":27737621,"end":27799365,"audio":false},{"filename":"/modes/prologue.lua","crunched":0,"start":27799365,"end":27826501,"audio":false},{"filename":"/modes/room32.lua","crunched":0,"start":27826501,"end":27826916,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":27826916,"end":27833108,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":27833108,"end":27851265,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":27851265,"end":27854557,"audio":false},{"filename":"/src/backdrop.lua","crunched":0,"start":27854557,"end":27858129,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":27858129,"end":27914885,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":27914885,"end":27922944,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":27922944,"end":27932568,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":27932568,"end":27948621,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":27948621,"end":27981248,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":27981248,"end":27982770,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":27982770,"end":28000957,"audio":false},{"filename":"/src/intro.lua","crunched":0,"start":28000957,"end":28005289,"audio":false},{"filename":"/src/music.lua","crunched":0,"start":28005289,"end":28008228,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":28008228,"end":28010997,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":28010997,"end":28014778,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":28014778,"end":28032556,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":28032556,"end":28152990,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":28152990,"end":28181808,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":28181808,"end":28202844,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":28202844,"end":28219766,"audio":false},{"filename":"/src/render/wartable.lua","crunched":0,"start":28219766,"end":28239386,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":28239386,"end":28294657,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":28294657,"end":28295738,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":28295738,"end":28306694,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":28306694,"end":28345714,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":28345714,"end":28352578,"audio":false},{"filename":"/src/splash.lua","crunched":0,"start":28352578,"end":28355551,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":28355551,"end":28358802,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":28358802,"end":28368950,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":28368950,"end":28371954,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":28371954,"end":28380363,"audio":false},{"filename":"/tests/bot.lua","crunched":0,"start":28380363,"end":28391442,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":28391442,"end":28391844,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":28391844,"end":28493383,"audio":false},{"filename":"/tests/smoke.lua","crunched":0,"start":28493383,"end":28497957,"audio":false}]});

})();
