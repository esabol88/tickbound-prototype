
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
  loadPackage({"package_uuid":"a7d896b2-0373-4415-a758-b7ce9872712c","remote_package_size":2070252,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":10711,"end":12291,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":12291,"end":13907,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":13907,"end":15503,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":15503,"end":70759,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":70759,"end":75111,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":75111,"end":129459,"audio":false},{"filename":"/art/fonts/Cinzel-Bold.ttf","crunched":0,"start":129459,"end":198227,"audio":false},{"filename":"/art/fonts/Cinzel-OFL.txt","crunched":0,"start":198227,"end":202610,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":202610,"end":203288,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":203288,"end":205594,"audio":false},{"filename":"/art/hero/captain32.png","crunched":0,"start":205594,"end":224012,"audio":false},{"filename":"/art/people16/aldo.png","crunched":0,"start":224012,"end":225968,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":225968,"end":227912,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":227912,"end":229898,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":229898,"end":231912,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":231912,"end":233575,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":233575,"end":235474,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":235474,"end":237330,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":237330,"end":239303,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":239303,"end":241312,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":241312,"end":243237,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":243237,"end":245064,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":245064,"end":246721,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":246721,"end":248856,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":248856,"end":250178,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":250178,"end":252088,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":252088,"end":254071,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":254071,"end":255833,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":255833,"end":258937,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":258937,"end":260137,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":260137,"end":272795,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":272795,"end":289628,"audio":false},{"filename":"/art/tiles32/keep.png","crunched":0,"start":289628,"end":291591,"audio":false},{"filename":"/art/tiles32/keep32.png","crunched":0,"start":291591,"end":354895,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":354895,"end":623187,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":623187,"end":623555,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":623555,"end":624492,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":624492,"end":625122,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":625122,"end":626490,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":626490,"end":769859,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":769859,"end":777967,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":777967,"end":786182,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":786182,"end":794318,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":794318,"end":802625,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":802625,"end":810831,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":810831,"end":817865,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":817865,"end":826396,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":826396,"end":833979,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":833979,"end":840368,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":840368,"end":847270,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":847270,"end":857677,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":857677,"end":865471,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":865471,"end":874612,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":874612,"end":882790,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":882790,"end":891179,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":891179,"end":899135,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":899135,"end":906913,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":906913,"end":914797,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":914797,"end":922262,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":922262,"end":929175,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":929175,"end":937245,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":937245,"end":947017,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":947017,"end":956214,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":956214,"end":978061,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":978061,"end":987723,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":987723,"end":997292,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":997292,"end":1015648,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":1015648,"end":1025250,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":1025250,"end":1037027,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":1037027,"end":1048590,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":1048590,"end":1064829,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":1064829,"end":1075084,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":1075084,"end":1088022,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":1088022,"end":1099515,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":1099515,"end":1108940,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":1108940,"end":1128306,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":1128306,"end":1140696,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":1140696,"end":1161734,"audio":true},{"filename":"/conf.lua","crunched":0,"start":1161734,"end":1162096,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":1162096,"end":1163471,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":1163471,"end":1167142,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":1167142,"end":1175142,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":1175142,"end":1175385,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":1175385,"end":1177264,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":1177264,"end":1178092,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":1178092,"end":1180915,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":1180915,"end":1181482,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":1181482,"end":1182891,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":1182891,"end":1185666,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":1185666,"end":1194029,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":1194029,"end":1197410,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":1197410,"end":1200496,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":1200496,"end":1201992,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":1201992,"end":1204142,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":1204142,"end":1207245,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":1207245,"end":1207854,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":1207854,"end":1212625,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":1212625,"end":1226779,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":1226779,"end":1246289,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":1246289,"end":1247692,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":1247692,"end":1267912,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":1267912,"end":1269922,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":1269922,"end":1288486,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":1288486,"end":1305765,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":1305765,"end":1309128,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":1309128,"end":1310056,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":1310056,"end":1310806,"audio":false},{"filename":"/main.lua","crunched":0,"start":1310806,"end":1346590,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":1346590,"end":1347536,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":1347536,"end":1349867,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":1349867,"end":1384089,"audio":false},{"filename":"/maps/room32.lua","crunched":0,"start":1384089,"end":1385959,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":1385959,"end":1387349,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":1387349,"end":1388476,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":1388476,"end":1390683,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":1390683,"end":1390975,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":1390975,"end":1404211,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":1404211,"end":1454022,"audio":false},{"filename":"/modes/room32.lua","crunched":0,"start":1454022,"end":1454437,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":1454437,"end":1460629,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":1460629,"end":1478786,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":1478786,"end":1482078,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":1482078,"end":1538379,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":1538379,"end":1546438,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":1546438,"end":1556062,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":1556062,"end":1572115,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":1572115,"end":1603885,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":1603885,"end":1605407,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":1605407,"end":1621666,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":1621666,"end":1624435,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":1624435,"end":1628216,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":1628216,"end":1645944,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":1645944,"end":1771525,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":1771525,"end":1793688,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":1793688,"end":1819970,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":1819970,"end":1836892,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":1836892,"end":1886969,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":1886969,"end":1888050,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":1888050,"end":1899006,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":1899006,"end":1934696,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":1934696,"end":1941560,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":1941560,"end":1944811,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":1944811,"end":1954959,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":1954959,"end":1957963,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":1957963,"end":1965841,"audio":false},{"filename":"/tests/bot.lua","crunched":0,"start":1965841,"end":1976920,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":1976920,"end":1977322,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":1977322,"end":2066756,"audio":false},{"filename":"/tests/smoke.lua","crunched":0,"start":2066756,"end":2070252,"audio":false}]});

})();
