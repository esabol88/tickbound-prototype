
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
  loadPackage({"package_uuid":"b9b91244-31c1-4ef9-8a87-a4d2ce2c9480","remote_package_size":1961876,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":10711,"end":12291,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":12291,"end":13907,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":13907,"end":15503,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":15503,"end":70759,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":70759,"end":75111,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":75111,"end":129459,"audio":false},{"filename":"/art/fonts/Cinzel-Bold.ttf","crunched":0,"start":129459,"end":198227,"audio":false},{"filename":"/art/fonts/Cinzel-OFL.txt","crunched":0,"start":198227,"end":202610,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":202610,"end":203288,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":203288,"end":205649,"audio":false},{"filename":"/art/people16/aldo.png","crunched":0,"start":205649,"end":207605,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":207605,"end":209549,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":209549,"end":211535,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":211535,"end":213549,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":213549,"end":215212,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":215212,"end":217111,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":217111,"end":218967,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":218967,"end":220940,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":220940,"end":222949,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":222949,"end":224874,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":224874,"end":226701,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":226701,"end":228358,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":228358,"end":230493,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":230493,"end":231815,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":231815,"end":233725,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":233725,"end":235708,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":235708,"end":237470,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":237470,"end":240574,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":240574,"end":241774,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":241774,"end":254432,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":254432,"end":271265,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":271265,"end":539557,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":539557,"end":539925,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":539925,"end":540862,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":540862,"end":541492,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":541492,"end":542860,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":542860,"end":686229,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":686229,"end":694337,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":694337,"end":702552,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":702552,"end":710688,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":710688,"end":718995,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":718995,"end":727201,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":727201,"end":734235,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":734235,"end":742766,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":742766,"end":750349,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":750349,"end":756738,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":756738,"end":763640,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":763640,"end":774047,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":774047,"end":781841,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":781841,"end":790982,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":790982,"end":799160,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":799160,"end":807549,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":807549,"end":815505,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":815505,"end":823283,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":823283,"end":831167,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":831167,"end":838632,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":838632,"end":845545,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":845545,"end":853615,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":853615,"end":863387,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":863387,"end":872584,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":872584,"end":894431,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":894431,"end":904093,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":904093,"end":913662,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":913662,"end":932018,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":932018,"end":941620,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":941620,"end":953397,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":953397,"end":964960,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":964960,"end":981199,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":981199,"end":991454,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":991454,"end":1004392,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":1004392,"end":1015885,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":1015885,"end":1025310,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":1025310,"end":1044676,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":1044676,"end":1057066,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":1057066,"end":1078104,"audio":true},{"filename":"/conf.lua","crunched":0,"start":1078104,"end":1078466,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":1078466,"end":1079841,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":1079841,"end":1083512,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":1083512,"end":1091512,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":1091512,"end":1091755,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":1091755,"end":1093634,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":1093634,"end":1094462,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":1094462,"end":1097285,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":1097285,"end":1097852,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":1097852,"end":1099261,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":1099261,"end":1102036,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":1102036,"end":1110399,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":1110399,"end":1113780,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":1113780,"end":1116866,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":1116866,"end":1118362,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":1118362,"end":1120512,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":1120512,"end":1123615,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":1123615,"end":1124224,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":1124224,"end":1128995,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":1128995,"end":1143149,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":1143149,"end":1162659,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":1162659,"end":1164062,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":1164062,"end":1184282,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":1184282,"end":1186292,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":1186292,"end":1200573,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":1200573,"end":1213129,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":1213129,"end":1216492,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":1216492,"end":1217420,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":1217420,"end":1218170,"audio":false},{"filename":"/main.lua","crunched":0,"start":1218170,"end":1253408,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":1253408,"end":1254354,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":1254354,"end":1256685,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":1256685,"end":1290907,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":1290907,"end":1292297,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":1292297,"end":1293424,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":1293424,"end":1295631,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":1295631,"end":1295923,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":1295923,"end":1309159,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":1309159,"end":1358970,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":1358970,"end":1365162,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":1365162,"end":1383319,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":1383319,"end":1386611,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":1386611,"end":1442912,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":1442912,"end":1450971,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":1450971,"end":1460595,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":1460595,"end":1476648,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":1476648,"end":1508418,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":1508418,"end":1509940,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":1509940,"end":1526199,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":1526199,"end":1528968,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":1528968,"end":1532749,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":1532749,"end":1550406,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":1550406,"end":1675987,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":1675987,"end":1698150,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":1698150,"end":1714662,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":1714662,"end":1731584,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":1731584,"end":1778593,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":1778593,"end":1779674,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":1779674,"end":1790630,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":1790630,"end":1826320,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":1826320,"end":1833184,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":1833184,"end":1836435,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":1836435,"end":1846583,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":1846583,"end":1849587,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":1849587,"end":1857465,"audio":false},{"filename":"/tests/bot.lua","crunched":0,"start":1857465,"end":1868544,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":1868544,"end":1868946,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":1868946,"end":1958380,"audio":false},{"filename":"/tests/smoke.lua","crunched":0,"start":1958380,"end":1961876,"audio":false}]});

})();
