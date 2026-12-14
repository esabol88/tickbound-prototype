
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
  loadPackage({"package_uuid":"d63bdb29-8a86-4116-9e77-d1fb15b29a92","remote_package_size":41440016,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/env32/CryptAndCastle.png","crunched":0,"start":10711,"end":109131,"audio":false},{"filename":"/art/env32/Examples/Hall.csv","crunched":0,"start":109131,"end":109588,"audio":false},{"filename":"/art/env32/Examples/Hall.png","crunched":0,"start":109588,"end":370990,"audio":false},{"filename":"/art/env32/Examples/Keep.csv","crunched":0,"start":370990,"end":371443,"audio":false},{"filename":"/art/env32/Examples/Light.png","crunched":0,"start":371443,"end":501284,"audio":false},{"filename":"/art/env32/Examples/Lit.png","crunched":0,"start":501284,"end":790770,"audio":false},{"filename":"/art/env32/Examples/Recessed-Keep.png","crunched":0,"start":790770,"end":1192388,"audio":false},{"filename":"/art/env32/Examples/Unlit.png","crunched":0,"start":1192388,"end":1491277,"audio":false},{"filename":"/art/env32/Examples/placements.json","crunched":0,"start":1491277,"end":1491491,"audio":false},{"filename":"/art/env32/Flagstones.png","crunched":0,"start":1491491,"end":1515477,"audio":false},{"filename":"/art/env32/Furnishings.png","crunched":0,"start":1515477,"end":1745154,"audio":false},{"filename":"/art/env32/Furniture.csv","crunched":0,"start":1745154,"end":1745503,"audio":false},{"filename":"/art/env32/Index.csv","crunched":0,"start":1745503,"end":1769590,"audio":false},{"filename":"/art/env32/Keep.png","crunched":0,"start":1769590,"end":1779378,"audio":false},{"filename":"/art/env32/Pass.png","crunched":0,"start":1779378,"end":1798261,"audio":false},{"filename":"/art/env32/README.txt","crunched":0,"start":1798261,"end":1799451,"audio":false},{"filename":"/art/env32/Stairs32-README.txt","crunched":0,"start":1799451,"end":1799670,"audio":false},{"filename":"/art/env32/Stairs32.png","crunched":0,"start":1799670,"end":1813277,"audio":false},{"filename":"/art/env32/Walls.png","crunched":0,"start":1813277,"end":2081676,"audio":false},{"filename":"/art/env32/Wear.png","crunched":0,"start":2081676,"end":2082024,"audio":false},{"filename":"/art/env32/Weathering.png","crunched":0,"start":2082024,"end":2096283,"audio":false},{"filename":"/art/env32/World.png","crunched":0,"start":2096283,"end":2506356,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":2506356,"end":2507936,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":2507936,"end":2509552,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":2509552,"end":2511148,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":2511148,"end":2566404,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":2566404,"end":2570756,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":2570756,"end":2625104,"audio":false},{"filename":"/art/fonts/Cinzel-Bold.ttf","crunched":0,"start":2625104,"end":2693872,"audio":false},{"filename":"/art/fonts/Cinzel-OFL.txt","crunched":0,"start":2693872,"end":2698255,"audio":false},{"filename":"/art/fonts/Liberation-LICENSE.txt","crunched":0,"start":2698255,"end":2704011,"audio":false},{"filename":"/art/fonts/LiberationSans-Bold.ttf","crunched":0,"start":2704011,"end":3118579,"audio":false},{"filename":"/art/fonts/LiberationSans-Regular.ttf","crunched":0,"start":3118579,"end":3529399,"audio":false},{"filename":"/art/fonts/Noto-LICENSE.txt","crunched":0,"start":3529399,"end":3534607,"audio":false},{"filename":"/art/fonts/NotoSerif-Regular.ttf","crunched":0,"start":3534607,"end":4123483,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":4123483,"end":4124161,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":4124161,"end":4126467,"audio":false},{"filename":"/art/hero/captain32.png","crunched":0,"start":4126467,"end":4144902,"audio":false},{"filename":"/art/intro/intro.ogv","crunched":0,"start":4144902,"end":22678579,"audio":false},{"filename":"/art/intro/last.jpg","crunched":0,"start":22678579,"end":23005901,"audio":false},{"filename":"/art/intro/menu.jpg","crunched":0,"start":23005901,"end":23326227,"audio":false},{"filename":"/art/music/ascent.ogg","crunched":0,"start":23326227,"end":23972194,"audio":true},{"filename":"/art/music/title_loop.ogg","crunched":0,"start":23972194,"end":24578712,"audio":true},{"filename":"/art/people16/aldo.png","crunched":0,"start":24578712,"end":24580668,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":24580668,"end":24582612,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":24582612,"end":24584598,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":24584598,"end":24586612,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":24586612,"end":24588275,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":24588275,"end":24590174,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":24590174,"end":24592030,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":24592030,"end":24594003,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":24594003,"end":24596012,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":24596012,"end":24597937,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":24597937,"end":24599764,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":24599764,"end":24601421,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":24601421,"end":24603556,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":24603556,"end":24604878,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":24604878,"end":24606788,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":24606788,"end":24608771,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":24608771,"end":24610533,"audio":false},{"filename":"/art/roster32/04.png","crunched":0,"start":24610533,"end":24646682,"audio":false},{"filename":"/art/roster32/05.png","crunched":0,"start":24646682,"end":24685413,"audio":false},{"filename":"/art/roster32/06.png","crunched":0,"start":24685413,"end":24721254,"audio":false},{"filename":"/art/roster32/07.png","crunched":0,"start":24721254,"end":24762887,"audio":false},{"filename":"/art/roster32/08.png","crunched":0,"start":24762887,"end":24798629,"audio":false},{"filename":"/art/roster32/09.png","crunched":0,"start":24798629,"end":24840951,"audio":false},{"filename":"/art/roster32/10.png","crunched":0,"start":24840951,"end":24874086,"audio":false},{"filename":"/art/roster32/11.png","crunched":0,"start":24874086,"end":24911983,"audio":false},{"filename":"/art/roster32/12.png","crunched":0,"start":24911983,"end":24946725,"audio":false},{"filename":"/art/roster32/13.png","crunched":0,"start":24946725,"end":24982490,"audio":false},{"filename":"/art/roster32/14.png","crunched":0,"start":24982490,"end":25018796,"audio":false},{"filename":"/art/roster32/15.png","crunched":0,"start":25018796,"end":25063136,"audio":false},{"filename":"/art/roster32/16.png","crunched":0,"start":25063136,"end":25100000,"audio":false},{"filename":"/art/roster32/17.png","crunched":0,"start":25100000,"end":25141158,"audio":false},{"filename":"/art/roster32/18.png","crunched":0,"start":25141158,"end":25179110,"audio":false},{"filename":"/art/roster32/19.png","crunched":0,"start":25179110,"end":25217829,"audio":false},{"filename":"/art/roster32/20.png","crunched":0,"start":25217829,"end":25250488,"audio":false},{"filename":"/art/roster32/21.png","crunched":0,"start":25250488,"end":25289233,"audio":false},{"filename":"/art/roster32/22.png","crunched":0,"start":25289233,"end":25335678,"audio":false},{"filename":"/art/roster32/23.png","crunched":0,"start":25335678,"end":25371291,"audio":false},{"filename":"/art/roster32/24.png","crunched":0,"start":25371291,"end":25404730,"audio":false},{"filename":"/art/roster32/25.png","crunched":0,"start":25404730,"end":25442566,"audio":false},{"filename":"/art/roster32/26.png","crunched":0,"start":25442566,"end":25476937,"audio":false},{"filename":"/art/roster32/27.png","crunched":0,"start":25476937,"end":25519496,"audio":false},{"filename":"/art/roster32/28.png","crunched":0,"start":25519496,"end":25558416,"audio":false},{"filename":"/art/roster32/29.png","crunched":0,"start":25558416,"end":25590839,"audio":false},{"filename":"/art/roster32/30.png","crunched":0,"start":25590839,"end":25629422,"audio":false},{"filename":"/art/roster32/31.png","crunched":0,"start":25629422,"end":25668362,"audio":false},{"filename":"/art/roster32/32.png","crunched":0,"start":25668362,"end":25699877,"audio":false},{"filename":"/art/roster32/33.png","crunched":0,"start":25699877,"end":25739052,"audio":false},{"filename":"/art/roster32/34.png","crunched":0,"start":25739052,"end":25775867,"audio":false},{"filename":"/art/roster32/35.png","crunched":0,"start":25775867,"end":25813871,"audio":false},{"filename":"/art/roster32/36.png","crunched":0,"start":25813871,"end":25851982,"audio":false},{"filename":"/art/roster32/37.png","crunched":0,"start":25851982,"end":25893012,"audio":false},{"filename":"/art/roster32/38.png","crunched":0,"start":25893012,"end":25932103,"audio":false},{"filename":"/art/roster32/39.png","crunched":0,"start":25932103,"end":25970931,"audio":false},{"filename":"/art/roster32/40.png","crunched":0,"start":25970931,"end":26009060,"audio":false},{"filename":"/art/roster32/41.png","crunched":0,"start":26009060,"end":26050709,"audio":false},{"filename":"/art/roster32/42.png","crunched":0,"start":26050709,"end":26085021,"audio":false},{"filename":"/art/roster32/43.png","crunched":0,"start":26085021,"end":26122577,"audio":false},{"filename":"/art/roster32/44.png","crunched":0,"start":26122577,"end":26161537,"audio":false},{"filename":"/art/roster32/45.png","crunched":0,"start":26161537,"end":26196692,"audio":false},{"filename":"/art/roster32/46.png","crunched":0,"start":26196692,"end":26232238,"audio":false},{"filename":"/art/roster32/47.png","crunched":0,"start":26232238,"end":26267411,"audio":false},{"filename":"/art/roster32/48.png","crunched":0,"start":26267411,"end":26305980,"audio":false},{"filename":"/art/roster32/49.png","crunched":0,"start":26305980,"end":26343775,"audio":false},{"filename":"/art/roster32/50.png","crunched":0,"start":26343775,"end":26384531,"audio":false},{"filename":"/art/roster32/51.png","crunched":0,"start":26384531,"end":26428814,"audio":false},{"filename":"/art/roster32/52.png","crunched":0,"start":26428814,"end":26466076,"audio":false},{"filename":"/art/roster32/53.png","crunched":0,"start":26466076,"end":26500713,"audio":false},{"filename":"/art/roster32/54.png","crunched":0,"start":26500713,"end":26534604,"audio":false},{"filename":"/art/roster32/55.png","crunched":0,"start":26534604,"end":26573809,"audio":false},{"filename":"/art/roster32/56.png","crunched":0,"start":26573809,"end":26613455,"audio":false},{"filename":"/art/roster32/57.png","crunched":0,"start":26613455,"end":26655657,"audio":false},{"filename":"/art/roster32/58.png","crunched":0,"start":26655657,"end":26691336,"audio":false},{"filename":"/art/roster32/59.png","crunched":0,"start":26691336,"end":26728929,"audio":false},{"filename":"/art/roster32/60.png","crunched":0,"start":26728929,"end":26770550,"audio":false},{"filename":"/art/roster32/61.png","crunched":0,"start":26770550,"end":26807704,"audio":false},{"filename":"/art/roster32/62.png","crunched":0,"start":26807704,"end":26847556,"audio":false},{"filename":"/art/roster32/63.png","crunched":0,"start":26847556,"end":26882485,"audio":false},{"filename":"/art/roster32/64.png","crunched":0,"start":26882485,"end":26921683,"audio":false},{"filename":"/art/roster32/65.png","crunched":0,"start":26921683,"end":26962438,"audio":false},{"filename":"/art/roster32/66.png","crunched":0,"start":26962438,"end":27008468,"audio":false},{"filename":"/art/roster32/67.png","crunched":0,"start":27008468,"end":27042782,"audio":false},{"filename":"/art/roster32/68.png","crunched":0,"start":27042782,"end":27086687,"audio":false},{"filename":"/art/roster32/69.png","crunched":0,"start":27086687,"end":27126178,"audio":false},{"filename":"/art/roster32/70.png","crunched":0,"start":27126178,"end":27166132,"audio":false},{"filename":"/art/roster32/71.png","crunched":0,"start":27166132,"end":27208052,"audio":false},{"filename":"/art/roster32/72.png","crunched":0,"start":27208052,"end":27246336,"audio":false},{"filename":"/art/roster32/73.png","crunched":0,"start":27246336,"end":27289638,"audio":false},{"filename":"/art/roster32/74.png","crunched":0,"start":27289638,"end":27331163,"audio":false},{"filename":"/art/roster32/75.png","crunched":0,"start":27331163,"end":27366992,"audio":false},{"filename":"/art/roster32/76.png","crunched":0,"start":27366992,"end":27402816,"audio":false},{"filename":"/art/roster32/Layout.txt","crunched":0,"start":27402816,"end":27403484,"audio":false},{"filename":"/art/siege/Duel.png","crunched":0,"start":27403484,"end":27774836,"audio":false},{"filename":"/art/siege/Parry.png","crunched":0,"start":27774836,"end":30466147,"audio":false},{"filename":"/art/siege/Siege.png","crunched":0,"start":30466147,"end":30772628,"audio":false},{"filename":"/art/siege/cast/Clan-axeman.png","crunched":0,"start":30772628,"end":30773377,"audio":false},{"filename":"/art/siege/cast/Clan-spearman.png","crunched":0,"start":30773377,"end":30774091,"audio":false},{"filename":"/art/siege/cast/Ealhstan.png","crunched":0,"start":30774091,"end":30774762,"audio":false},{"filename":"/art/siege/cast/Freawyn-bow.png","crunched":0,"start":30774762,"end":30775492,"audio":false},{"filename":"/art/siege/cast/Freawyn-lunge.png","crunched":0,"start":30775492,"end":30776211,"audio":false},{"filename":"/art/siege/cast/Garmund.png","crunched":0,"start":30776211,"end":30776954,"audio":false},{"filename":"/art/siege/cast/Hama-charge.png","crunched":0,"start":30776954,"end":30777764,"audio":false},{"filename":"/art/siege/cast/Hama-guard.png","crunched":0,"start":30777764,"end":30778541,"audio":false},{"filename":"/art/siege/cast/Osric.png","crunched":0,"start":30778541,"end":30779257,"audio":false},{"filename":"/art/siege/duels/01-strike-strike.png","crunched":0,"start":30779257,"end":31530297,"audio":false},{"filename":"/art/siege/duels/02-strike-guard.png","crunched":0,"start":31530297,"end":32202990,"audio":false},{"filename":"/art/siege/duels/03-strike-feint.png","crunched":0,"start":32202990,"end":32861853,"audio":false},{"filename":"/art/siege/duels/04-guard-strike.png","crunched":0,"start":32861853,"end":33542952,"audio":false},{"filename":"/art/siege/duels/05-guard-guard.png","crunched":0,"start":33542952,"end":34171751,"audio":false},{"filename":"/art/siege/duels/06-guard-feint.png","crunched":0,"start":34171751,"end":34813699,"audio":false},{"filename":"/art/siege/duels/07-feint-strike.png","crunched":0,"start":34813699,"end":35436968,"audio":false},{"filename":"/art/siege/duels/08-feint-guard.png","crunched":0,"start":35436968,"end":36089311,"audio":false},{"filename":"/art/siege/duels/09-feint-feint.png","crunched":0,"start":36089311,"end":36680875,"audio":false},{"filename":"/art/siege/duels/10-critical-hit.png","crunched":0,"start":36680875,"end":37470576,"audio":false},{"filename":"/art/siege/duels/11-disarm.png","crunched":0,"start":37470576,"end":38170381,"audio":false},{"filename":"/art/siege/duels/12-killing-blow.png","crunched":0,"start":38170381,"end":38795463,"audio":false},{"filename":"/art/siege/duels/outcomes.json","crunched":0,"start":38795463,"end":38798091,"audio":false},{"filename":"/art/siege/icons/blade.png","crunched":0,"start":38798091,"end":38799188,"audio":false},{"filename":"/art/siege/icons/book.png","crunched":0,"start":38799188,"end":38801239,"audio":false},{"filename":"/art/siege/icons/crest.png","crunched":0,"start":38801239,"end":38802894,"audio":false},{"filename":"/art/siege/icons/door.png","crunched":0,"start":38802894,"end":38805189,"audio":false},{"filename":"/art/siege/icons/knife.png","crunched":0,"start":38805189,"end":38806215,"audio":false},{"filename":"/art/siege/icons/scroll.png","crunched":0,"start":38806215,"end":38807571,"audio":false},{"filename":"/art/siege/menu-focus.png","crunched":0,"start":38807571,"end":38818434,"audio":false},{"filename":"/art/splash/igs_logo.png","crunched":0,"start":38818434,"end":39054194,"audio":false},{"filename":"/art/splash/planets.jpg","crunched":0,"start":39054194,"end":39404843,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":39404843,"end":39407947,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":39407947,"end":39409147,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":39409147,"end":39421805,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":39421805,"end":39438638,"audio":false},{"filename":"/art/tiles32/keep.png","crunched":0,"start":39438638,"end":39440601,"audio":false},{"filename":"/art/tiles32/keep32.png","crunched":0,"start":39440601,"end":39503905,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":39503905,"end":39772197,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":39772197,"end":39772565,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":39772565,"end":39773502,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":39773502,"end":39774132,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":39774132,"end":39775500,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":39775500,"end":39918869,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":39918869,"end":39926977,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":39926977,"end":39935192,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":39935192,"end":39943328,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":39943328,"end":39951635,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":39951635,"end":39959841,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":39959841,"end":39966875,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":39966875,"end":39975406,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":39975406,"end":39982989,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":39982989,"end":39989378,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":39989378,"end":39996280,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":39996280,"end":40006687,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":40006687,"end":40014481,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":40014481,"end":40023622,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":40023622,"end":40031800,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":40031800,"end":40040189,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":40040189,"end":40048145,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":40048145,"end":40055923,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":40055923,"end":40063807,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":40063807,"end":40071272,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":40071272,"end":40078185,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":40078185,"end":40086255,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":40086255,"end":40096027,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":40096027,"end":40105224,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":40105224,"end":40127071,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":40127071,"end":40136733,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":40136733,"end":40146302,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":40146302,"end":40164658,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":40164658,"end":40174260,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":40174260,"end":40186037,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":40186037,"end":40197600,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":40197600,"end":40213839,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":40213839,"end":40224094,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":40224094,"end":40237032,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":40237032,"end":40248525,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":40248525,"end":40257950,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":40257950,"end":40277316,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":40277316,"end":40289706,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":40289706,"end":40310744,"audio":true},{"filename":"/conf.lua","crunched":0,"start":40310744,"end":40311160,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":40311160,"end":40312535,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":40312535,"end":40316206,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":40316206,"end":40324920,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":40324920,"end":40325168,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":40325168,"end":40327086,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":40327086,"end":40327914,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":40327914,"end":40330737,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":40330737,"end":40331304,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":40331304,"end":40332699,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":40332699,"end":40335474,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":40335474,"end":40344277,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":40344277,"end":40347658,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":40347658,"end":40350744,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":40350744,"end":40352240,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":40352240,"end":40354390,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":40354390,"end":40358331,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":40358331,"end":40358940,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":40358940,"end":40363711,"audio":false},{"filename":"/data/roster32.lua","crunched":0,"start":40363711,"end":40366781,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":40366781,"end":40382613,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":40382613,"end":40402123,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":40402123,"end":40403526,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":40403526,"end":40423740,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":40423740,"end":40425750,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":40425750,"end":40445014,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":40445014,"end":40466229,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":40466229,"end":40469592,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":40469592,"end":40470507,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":40470507,"end":40471257,"audio":false},{"filename":"/main.lua","crunched":0,"start":40471257,"end":40517750,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":40517750,"end":40518696,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":40518696,"end":40521027,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":40521027,"end":40555526,"audio":false},{"filename":"/maps/prologue_camp.lua","crunched":0,"start":40555526,"end":40556349,"audio":false},{"filename":"/maps/prologue_croft.lua","crunched":0,"start":40556349,"end":40557287,"audio":false},{"filename":"/maps/prologue_gate.lua","crunched":0,"start":40557287,"end":40558385,"audio":false},{"filename":"/maps/prologue_inn.lua","crunched":0,"start":40558385,"end":40560318,"audio":false},{"filename":"/maps/prologue_road.lua","crunched":0,"start":40560318,"end":40561657,"audio":false},{"filename":"/maps/room32.lua","crunched":0,"start":40561657,"end":40563527,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":40563527,"end":40564917,"audio":false},{"filename":"/maps/tabletop.lua","crunched":0,"start":40564917,"end":40565850,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":40565850,"end":40566977,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":40566977,"end":40569184,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":40569184,"end":40569476,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":40569476,"end":40585254,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":40585254,"end":40646998,"audio":false},{"filename":"/modes/prologue.lua","crunched":0,"start":40646998,"end":40688901,"audio":false},{"filename":"/modes/room32.lua","crunched":0,"start":40688901,"end":40689316,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":40689316,"end":40695508,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":40695508,"end":40713665,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":40713665,"end":40716957,"audio":false},{"filename":"/src/backdrop.lua","crunched":0,"start":40716957,"end":40720529,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":40720529,"end":40777998,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":40777998,"end":40786057,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":40786057,"end":40795681,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":40795681,"end":40811734,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":40811734,"end":40844361,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":40844361,"end":40845883,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":40845883,"end":40864423,"audio":false},{"filename":"/src/intro.lua","crunched":0,"start":40864423,"end":40868755,"audio":false},{"filename":"/src/music.lua","crunched":0,"start":40868755,"end":40871694,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":40871694,"end":40874463,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":40874463,"end":40878244,"audio":false},{"filename":"/src/playtest.lua","crunched":0,"start":40878244,"end":40889706,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":40889706,"end":40907484,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":40907484,"end":41027894,"audio":false},{"filename":"/src/render/hd.lua","crunched":0,"start":41027894,"end":41037261,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":41037261,"end":41064891,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":41064891,"end":41086959,"audio":false},{"filename":"/src/render/siege.lua","crunched":0,"start":41086959,"end":41130823,"audio":false},{"filename":"/src/render/titlehd.lua","crunched":0,"start":41130823,"end":41136710,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":41136710,"end":41153632,"audio":false},{"filename":"/src/render/wartable.lua","crunched":0,"start":41153632,"end":41173252,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":41173252,"end":41228862,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":41228862,"end":41229943,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":41229943,"end":41240899,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":41240899,"end":41279919,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":41279919,"end":41286783,"audio":false},{"filename":"/src/splash.lua","crunched":0,"start":41286783,"end":41289756,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":41289756,"end":41293007,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":41293007,"end":41303155,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":41303155,"end":41306159,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":41306159,"end":41314568,"audio":false},{"filename":"/tests/bot.lua","crunched":0,"start":41314568,"end":41325647,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":41325647,"end":41326049,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":41326049,"end":41434914,"audio":false},{"filename":"/tests/smoke.lua","crunched":0,"start":41434914,"end":41440016,"audio":false}]});

})();
