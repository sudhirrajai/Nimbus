<template>
  <MainLayout>
    <Head title="File Manager" />
    <div class="container-fluid py-3" @click="closeContextMenu">

      <!-- Header -->
      <div class="row mb-2.5 position-relative" style="z-index: 1050;">
        <div class="col-12">
          <div class="glass-card p-2.5 px-3 position-relative" style="z-index: 1050;">
            <div class="d-flex flex-wrap justify-content-between align-items-center gap-2">
              <!-- Left: Title & Path Info -->
              <div class="d-flex align-items-center">
                <div class="icon-shape icon-md bg-gradient-primary shadow-primary text-center border-radius-xl me-3">
                  <i class="material-symbols-rounded opacity-10">folder_open</i>
                </div>
                <div>
                  <div class="d-flex align-items-center flex-wrap gap-2 mb-1">
                    <h4 class="font-weight-bolder mb-0">File Manager</h4>
                    <!-- Scope Badge -->
                    <span v-if="scope === 'root'" class="badge bg-gradient-danger text-xxs d-inline-flex align-items-center">
                      <i class="material-symbols-rounded text-xxs me-1">admin_panel_settings</i> Server Root (/)
                    </span>
                    <span v-else-if="scope === 'projects'" class="badge bg-gradient-info text-xxs d-inline-flex align-items-center">
                      <i class="material-symbols-rounded text-xxs me-1">folder_special</i> Web Projects (/var/www)
                    </span>
                    <span v-else class="badge bg-gradient-primary text-xxs d-inline-flex align-items-center">
                      <i class="material-symbols-rounded text-xxs me-1">language</i> {{ domain }}
                    </span>
                  </div>
                  <p class="mb-0 text-xs text-secondary font-monospace">
                    <span class="text-muted">{{ scope === 'root' ? '' : (scope === 'projects' ? '/var/www' : `/var/www/${domain}`) }}</span>
                    <span class="text-dark font-weight-bold">{{ currentPath ? (scope === 'root' ? '/' + currentPath : '/' + currentPath) : (scope === 'root' ? '/' : '') }}</span>
                  </p>
                </div>
              </div>

              <!-- Right: Scope Switchers & Quick Jump -->
              <div class="d-flex flex-wrap align-items-center gap-2">
                <!-- Scope Switch Buttons (for users with projects or root access) -->
                <div v-if="allowedScopes.includes('projects') || allowedScopes.includes('root')" class="btn-group btn-group-sm shadow-sm border-radius-lg overflow-hidden">
                  <button 
                    type="button" 
                    class="btn btn-sm mb-0" 
                    :class="scope === 'projects' ? 'bg-gradient-info text-white' : 'bg-white text-dark'"
                    @click="switchScope('projects')"
                    title="Browse all website projects in /var/www"
                  >
                    <i class="material-symbols-rounded text-xs me-1">folder_special</i>
                    <span>Web Projects</span>
                  </button>
                  <button 
                    v-if="allowedScopes.includes('root')" 
                    type="button" 
                    class="btn btn-sm mb-0" 
                    :class="scope === 'root' ? 'bg-gradient-danger text-white' : 'bg-white text-dark'"
                    @click="switchScope('root')"
                    title="Full Server Root access (/)"
                  >
                    <i class="material-symbols-rounded text-xs me-1">admin_panel_settings</i>
                    <span>Server Root</span>
                  </button>
                </div>

                <!-- Quick Domain Selector (Custom Emerald Glass Dropdown) -->
                <div 
                  v-if="availableDomains && availableDomains.length > 0" 
                  class="dropdown position-relative" 
                  ref="domainDropdownRef"
                  style="z-index: 1060;"
                >
                  <button 
                    class="btn btn-sm btn-dark mb-0 border-radius-lg dropdown-toggle-custom d-flex align-items-center gap-1.5 shadow-sm" 
                    type="button" 
                    @click.stop="toggleDomainDropdown"
                    :title="scope === 'domain' && domain ? 'Current: ' + domain : 'Jump to Website...'"
                  >
                    <i class="material-symbols-rounded text-sm text-emerald-400">public</i>
                    <span class="text-truncate" style="max-width: 170px;">
                      {{ scope === 'domain' && domain ? domain : 'Jump to Website...' }}
                    </span>
                    <i class="material-symbols-rounded text-xs ms-1 transition-transform" :class="{ 'rotate-180': domainDropdownOpen }">expand_more</i>
                  </button>

                  <ul 
                    class="dropdown-menu dropdown-menu-end shadow-2xl border-0 p-2 position-absolute" 
                    :class="{ 'show': domainDropdownOpen }"
                    :style="domainDropdownOpen ? 'display: block; min-width: 260px; max-height: 320px; overflow-y: auto; margin-top: 4px; z-index: 999999 !important;' : 'display: none;'"
                  >
                    <!-- Quick Search in Dropdown if more than 5 domains -->
                    <li v-if="availableDomains.length > 5" class="px-2 py-1 mb-1 border-bottom select-search-wrapper" style="border-color: rgba(16, 185, 129, 0.15) !important;">
                      <div class="select-search-box d-flex align-items-center gap-2 px-2.5 py-1.5 rounded-3">
                        <i class="material-symbols-rounded select-search-icon text-xs flex-shrink-0">search</i>
                        <input 
                          type="text" 
                          v-model="domainSearchQuery" 
                          class="border-0 bg-transparent p-0 select-search-input flex-grow-1" 
                          placeholder="Search websites..." 
                          @click.stop
                          @keydown.stop
                        />
                        <button v-if="domainSearchQuery" class="btn btn-link p-0 m-0 select-search-clear d-flex align-items-center" @click.stop="domainSearchQuery = ''">
                          <i class="material-symbols-rounded text-xs">close</i>
                        </button>
                      </div>
                    </li>

                    <li v-if="filteredAvailableDomains.length === 0" class="text-center py-2 text-xs text-secondary">
                      No websites found
                    </li>

                    <li v-for="d in filteredAvailableDomains" :key="d">
                      <a 
                        class="dropdown-item text-xs border-radius-md py-2 px-2.5 d-flex align-items-center justify-content-between" 
                        :class="{ 'active font-weight-bold': d === domain && scope === 'domain' }"
                        href="#" 
                        @click.prevent="onDomainSelect(d); domainDropdownOpen = false"
                      >
                        <span class="d-flex align-items-center text-truncate">
                          <i class="material-symbols-rounded text-sm me-2 text-info">public</i>
                          <span class="text-truncate font-weight-500">{{ d }}</span>
                        </span>
                        <i v-if="d === domain && scope === 'domain'" class="material-symbols-rounded text-xs text-success ms-2">check</i>
                      </a>
                    </li>
                  </ul>
                </div>

                <!-- Back button -->
                <button class="btn btn-sm btn-link text-secondary mb-0" @click="goBack">
                  <i class="material-symbols-rounded text-sm me-1">arrow_back</i>
                  {{ scope === 'domain' ? 'Domains' : 'Dashboard' }}
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- Alert -->
      <transition name="fade">
        <div class="row" v-if="alert.show">
          <div class="col-12">
            <div :class="`alert alert-${alert.type} alert-dismissible fade show border-radius-lg shadow-sm mb-4`">
              <span class="alert-icon">
                <i class="material-symbols-rounded">{{ alert.type === 'success' ? 'check_circle' : 'error' }}</i>
              </span>
              <span class="alert-text ms-2 font-weight-bold text-white">{{ alert.message }}</span>
              <button type="button" class="btn-close" @click="alert.show = false"></button>
            </div>
          </div>
        </div>
      </transition>

      <div class="row">
        <!-- Sidebar -->
        <div class="col-lg-3 col-md-4 mb-3">
          <div class="glass-card h-100 p-2.5 px-3">
            <h6 class="text-uppercase text-xxs font-weight-bolder opacity-7 mb-2">Quick Navigation</h6>
            <div class="nav-pills-container">
              <button class="nav-pill-btn" :class="{ active: !currentPath }" @click="navigateTo('')">
                <i class="material-symbols-rounded">{{ scope === 'root' ? 'admin_panel_settings' : (scope === 'projects' ? 'folder_special' : 'home') }}</i>
                <span>{{ displayScope || (scope === 'root' ? 'Server Root (/)' : (scope === 'projects' ? 'Web Projects (/var/www)' : 'Root Directory')) }}</span>
              </button>
              <button v-for="(crumb, index) in breadcrumbs.slice(1, -1)" :key="index" class="nav-pill-btn" @click="navigateTo(crumb.path)">
                <i class="material-symbols-rounded">subdirectory_arrow_right</i>
                <span>{{ crumb.name }}</span>
              </button>
            </div>

            <hr class="horizontal dark my-3">

            <h6 class="text-uppercase text-xxs font-weight-bolder opacity-7 mb-2">Git Repository</h6>
            <div v-if="gitInfo.available" class="git-status-card p-2.5 border-radius-lg bg-gray-100 mb-2.5 shadow-sm border border-white">
              <div class="d-flex align-items-center mb-2">
                <i class="material-symbols-rounded text-sm me-2" :class="gitInfo.dirty ? 'text-warning' : 'text-success'">
                  {{ gitInfo.dirty ? 'warning' : 'check_circle' }}
                </i>
                <span class="text-xs font-weight-bold text-dark">{{ gitInfo.branch }}</span>
              </div>
              <div class="progress progress-xs mb-0" style="height: 4px;">
                <div class="progress-bar" :class="gitInfo.dirty ? 'bg-warning' : 'bg-success'" role="progressbar" :style="{ width: gitInfo.dirty ? '70%' : '100%' }"></div>
              </div>
              <div class="mt-2 d-flex justify-content-between align-items-center">
                <span class="text-xxs text-secondary">Status: {{ gitInfo.dirty ? 'Modified' : 'Clean' }}</span>
                <button class="btn btn-link text-primary text-xxs p-0 mb-0 font-weight-bold" @click="scrollToGit">Manage</button>
              </div>
            </div>
            <div v-else class="text-center py-3 bg-gray-100 border-radius-lg mb-2.5 border border-dashed">
              <i class="material-symbols-rounded text-secondary opacity-5 fs-2 mb-1">account_tree</i>
              <p class="text-xs text-secondary mb-0">No repository detected</p>
            </div>
          </div>
        </div>

        <!-- Main Content Area -->
        <div class="col-lg-9 col-md-8">
          <!-- Toolbar -->
          <div class="glass-card mb-2.5 p-2 px-3">
            <div class="d-flex flex-wrap align-items-center justify-content-between gap-2">
              
              <!-- Action Buttons Group -->
              <div class="d-flex flex-wrap align-items-center gap-2">
                <div class="btn-group shadow-sm border-radius-lg overflow-hidden">
                  <button class="btn btn-sm bg-white mb-0 border-end" @click="showCreateFileModal = true">
                    <i class="material-symbols-rounded text-primary text-sm me-1">note_add</i>
                    <span>New File</span>
                  </button>
                  <button class="btn btn-sm bg-white mb-0" @click="showCreateDirModal = true">
                    <i class="material-symbols-rounded text-info text-sm me-1">create_new_folder</i>
                    <span>Folder</span>
                  </button>
                </div>

                <button class="btn btn-sm bg-gradient-primary mb-0 shadow-sm" @click="triggerUpload">
                  <i class="material-symbols-rounded text-sm me-1">upload</i>
                  <span>Upload</span>
                </button>
                <input ref="fileInput" type="file" style="display:none" @change="handleFileUpload" multiple />

                <button class="btn btn-sm bg-white mb-0 shadow-sm text-dark" @click="webTerminalRef?.openTerminal()">
                  <i class="material-symbols-rounded text-sm me-1 text-success">terminal</i>
                  <span>Terminal</span>
                </button>

                <button class="btn btn-sm bg-white mb-0 shadow-sm text-dark position-relative border" @click="openTrashModal" title="Open Recycle Bin">
                  <i class="material-symbols-rounded text-sm me-1 text-danger">delete_sweep</i>
                  <span>Recycle Bin</span>
                  <span v-if="trashTotalCount > 0" class="badge bg-gradient-danger text-xxs ms-1 px-2 py-0 border-radius-sm">
                    {{ trashTotalCount }}
                  </span>
                </button>
              </div>

              <!-- Search & Controls Group -->
              <div class="d-flex flex-wrap align-items-center gap-2 flex-grow-1 flex-xl-grow-0 justify-content-start justify-content-md-end">
                <!-- Search Box -->
                <div class="search-wrapper-premium shadow-sm flex-grow-1 flex-md-grow-0">
                  <div class="dropdown search-type-selector position-relative" ref="searchTypeRef">
                    <button 
                      class="btn btn-link p-0 m-0 border-0 bg-transparent text-xxs font-weight-bold text-dark d-flex align-items-center gap-1 dropdown-toggle-custom" 
                      type="button" 
                      @click="searchTypeDropdownOpen = !searchTypeDropdownOpen"
                    >
                      <i class="material-symbols-rounded text-sm text-success">filter_list</i>
                      <span>{{ searchType === 'filename' ? 'Name' : 'Content' }}</span>
                      <i class="material-symbols-rounded text-xxs ms-0.5 transition-transform" :class="{ 'rotate-180': searchTypeDropdownOpen }">expand_more</i>
                    </button>
                    <ul 
                      class="dropdown-menu shadow-xl border-0 p-1 position-absolute" 
                      :class="{ 'show': searchTypeDropdownOpen }"
                      :style="searchTypeDropdownOpen ? 'display: block; min-width: 125px; margin-top: 4px; z-index: 1055;' : 'display: none;'"
                    >
                      <li>
                        <a 
                          class="dropdown-item text-xs border-radius-md py-1.5 px-2 d-flex align-items-center gap-1.5" 
                          :class="{ 'active font-weight-bold': searchType === 'filename' }"
                          href="#" 
                          @click.prevent="searchType = 'filename'; searchTypeDropdownOpen = false"
                        >
                          <i class="material-symbols-rounded text-xs text-primary">description</i> Name
                        </a>
                      </li>
                      <li>
                        <a 
                          class="dropdown-item text-xs border-radius-md py-1.5 px-2 d-flex align-items-center gap-1.5" 
                          :class="{ 'active font-weight-bold': searchType === 'content' }"
                          href="#" 
                          @click.prevent="searchType = 'content'; searchTypeDropdownOpen = false"
                        >
                          <i class="material-symbols-rounded text-xs text-info">find_in_page</i> Content
                        </a>
                      </li>
                    </ul>
                  </div>
                  <div class="vr bg-gray-300 my-2" style="width: 1px;"></div>
                  <div class="search-input-box">
                    <i class="material-symbols-rounded text-sm text-secondary">search</i>
                    <input ref="searchInput" v-model="searchQuery" type="text" class="form-control border-0 bg-transparent ps-1" 
                      placeholder="Search files..." @keyup.enter="handleSearch" />
                    <button v-if="searchQuery" class="btn btn-link p-0 m-0 me-2" @click="searchQuery = ''; isSearching = false; loadFiles()">
                      <i class="material-symbols-rounded text-sm text-secondary">close</i>
                    </button>
                  </div>
                </div>
                
                <!-- Toggle Switches Container (In-depth & Hidden) -->
                <div class="toggle-switches-bar bg-gray-100 px-3 py-1 border-radius-lg border d-flex align-items-center gap-3">
                  <div class="form-check form-switch mb-0 ps-0 d-flex align-items-center gap-2">
                    <input class="form-check-input ms-0 me-1" type="checkbox" id="deepSearchToggle" v-model="deepSearch" style="width: 32px; height: 16px; min-width: 32px;">
                    <label class="form-check-label text-xxs text-dark font-weight-bold mb-0 cursor-pointer user-select-none" for="deepSearchToggle">In-depth</label>
                  </div>
                  <div class="vr bg-gray-300" style="height: 15px;"></div>
                  <div class="form-check form-switch mb-0 ps-0 d-flex align-items-center gap-2">
                    <input class="form-check-input ms-0 me-1" type="checkbox" id="showHiddenToggle" v-model="showHidden" @change="onToggleHidden" style="width: 32px; height: 16px; min-width: 32px;">
                    <label class="form-check-label text-xxs text-dark font-weight-bold mb-0 cursor-pointer user-select-none" for="showHiddenToggle">Hidden</label>
                  </div>
                </div>

                <!-- Action Icon Buttons -->
                <div class="d-flex align-items-center gap-1">
                  <button class="btn btn-icon-only btn-rounded bg-white mb-0 shadow-sm border" @click="showShortcutsHelp = true" title="Keyboard Shortcuts (F1 or ?)">
                    <i class="material-symbols-rounded text-lg text-dark">keyboard</i>
                  </button>

                  <button class="btn btn-icon-only btn-rounded bg-white mb-0 shadow-sm border" @click="loadFiles(true)" :disabled="loading" title="Refresh files (F5)">
                    <i class="material-symbols-rounded text-lg text-dark" :class="{ 'spin-animation': loading }">refresh</i>
                  </button>
                </div>
              </div>
            </div>

            <!-- Bulk actions overlay -->
            <transition name="slide-up">
              <div v-if="hasSelected" class="bulk-actions-overlay mt-3 p-2 border-radius-lg bg-gradient-dark d-flex flex-wrap align-items-center gap-2 shadow-lg">
                <span class="text-white text-xs font-weight-bold ms-3 me-auto">
                  <i class="material-symbols-rounded text-xs me-1">check_circle</i>
                  {{ selectedItems.length }} selected
                </span>
                <div class="d-flex align-items-center gap-1 flex-wrap ms-auto">
                  <button class="btn btn-xs btn-link text-white mb-0" @click="bulkCopyMove('copy')">Copy</button>
                  <button class="btn btn-xs btn-link text-white mb-0" @click="bulkCopyMove('move')">Move</button>
                  <button class="btn btn-xs btn-link text-white mb-0" @click="bulkZip">Zip</button>
                  <button class="btn btn-xs btn-link text-danger mb-0" @click="bulkDelete">Delete</button>
                  <div class="vr bg-white opacity-2 mx-1 d-none d-sm-block" style="height: 20px;"></div>
                  <button class="btn btn-xs btn-link text-white mb-0 opacity-7" @click="selectedItems = []; allSelected = false">Cancel</button>
                </div>
              </div>
            </transition>
          </div>

          <!-- Breadcrumbs bar -->
          <div class="glass-card mb-3 p-2 px-3 d-flex align-items-center shadow-sm">
            <nav aria-label="breadcrumb" class="flex-grow-1">
              <ol class="breadcrumb bg-transparent mb-0 p-0 align-items-center">
                <li v-for="(crumb, index) in breadcrumbs" :key="index" class="breadcrumb-item text-xs" :class="{ active: index === breadcrumbs.length - 1 }">
                  <a v-if="index < breadcrumbs.length - 1" href="#" @click.prevent="navigateTo(crumb.path)" class="text-secondary text-decoration-none d-inline-flex align-items-center">
                    <i v-if="index === 0" class="material-symbols-rounded text-xs me-1">
                      {{ scope === 'root' ? 'admin_panel_settings' : (scope === 'projects' ? 'folder_special' : 'home') }}
                    </i>
                    <span>{{ crumb.name }}</span>
                  </a>
                  <span v-else class="text-dark font-weight-bold d-inline-flex align-items-center">
                    <i v-if="index === 0" class="material-symbols-rounded text-xs me-1">
                      {{ scope === 'root' ? 'admin_panel_settings' : (scope === 'projects' ? 'folder_special' : 'home') }}
                    </i>
                    <span>{{ crumb.name }}</span>
                  </span>
                </li>
              </ol>
            </nav>
            <div class="d-flex align-items-center gap-3">
              <span class="text-xxs text-secondary font-weight-bolder text-uppercase ls-1">{{ items.length }} items</span>
              <button class="btn btn-link text-secondary mb-0 p-1" @click="toggleSelectAll" :title="allSelected ? 'Deselect All' : 'Select All'">
                <i class="material-symbols-rounded text-lg">{{ allSelected ? 'deselect' : 'select_all' }}</i>
              </button>
            </div>
          </div>

          <!-- File List Area -->
          <div class="glass-card p-0 overflow-hidden mb-4 shadow-sm border-0">
            <div class="table-responsive">
              <table class="table align-items-center mb-0">
                <thead class="bg-gray-50">
                  <tr>
                    <th style="width:48px" class="ps-3 text-center align-middle cursor-pointer" @click="toggleSelectAll">
                      <div class="form-check mb-0 d-flex align-items-center justify-content-center p-0">
                        <input type="checkbox" class="form-check-input ms-0 me-0 cursor-pointer" :checked="allSelected" @change="toggleSelectAll" @click.stop style="width: 18px; height: 18px; cursor: pointer; float: none;" title="Select All / Deselect All">
                      </div>
                    </th>
                    <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-7">Name</th>
                    <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-7 ps-2">Size</th>
                    <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-7 ps-2">Modified</th>
                    <th class="text-center text-uppercase text-secondary text-xxs font-weight-bolder opacity-7">Actions</th>
                  </tr>
                </thead>
                <tbody>
                  <tr v-for="item in paginatedItems" :key="item.name + item.type"
                    @contextmenu.prevent="openContextMenu($event, item)" 
                    @dblclick="handleDoubleClick(item)"
                    class="file-row-modern"
                    :class="{ 'selected': isSelected(item), 'opacity-5': item.hidden }">
                    <td style="width:48px" class="ps-3 text-center align-middle cursor-pointer" @click.stop="toggleSelectItem(item, $event)">
                      <div class="form-check mb-0 d-flex align-items-center justify-content-center p-0">
                        <input type="checkbox" class="form-check-input ms-0 me-0 cursor-pointer" :checked="isSelected(item)" @change.stop="toggleSelectItem(item, $event)" @click.stop style="width: 18px; height: 18px; cursor: pointer; float: none;" title="Select item">
                      </div>
                    </td>
                    <td>
                      <div class="d-flex px-2 py-2 align-items-center">
                        <div class="file-icon-box me-3 shadow-sm" :class="item.type === 'directory' ? 'bg-light-warning' : 'bg-light-info'">
                          <i class="material-symbols-rounded" :class="item.type === 'directory' ? 'text-warning' : 'text-info'">
                            {{ item.type === 'directory' ? 'folder' : (item.matchType === 'content' ? 'find_in_page' : 'description') }}
                          </i>
                        </div>
                        <div class="d-flex flex-column">
                          <a v-if="item.type === 'directory'" href="#" @click.prevent.stop="openDirectory(item.name)" class="text-sm font-weight-bold text-dark mb-0">
                            {{ item.name }}
                          </a>
                          <span v-else class="text-sm font-weight-bold text-dark mb-0">{{ item.name }}</span>
                          <div v-if="isSearching && item.path" class="d-flex align-items-center gap-2">
                            <span class="text-xxs text-primary font-weight-bold">{{ item.path }}</span>
                            <button class="btn btn-link p-0 m-0 text-xxs text-info" @click.stop="jumpToPath(item.path)" title="Go to folder">
                              <i class="material-symbols-rounded text-xs">open_in_new</i>
                            </button>
                          </div>
                          <span v-else class="text-xxs text-secondary">{{ item.permissions }}</span>
                        </div>
                      </div>
                    </td>
                    <td><span class="text-xs font-weight-bold text-dark">{{ item.type === 'directory' ? '--' : item.sizeFormatted }}</span></td>
                    <td><span class="text-xs text-secondary">{{ item.modified }}</span></td>
                    <td class="text-center">
                      <div class="d-flex justify-content-center gap-2">
                        <button v-if="item.type === 'file' && item.editable" class="action-btn-circle" @click.stop="editFile(item.name)" title="Edit">
                          <i class="material-symbols-rounded text-sm">edit_note</i>
                        </button>
                        <button v-if="item.type === 'file'" class="action-btn-circle" @click.stop="downloadFile(item.name)" title="Download">
                          <i class="material-symbols-rounded text-sm">download</i>
                        </button>
                        <button class="action-btn-circle" @click.stop="openContextMenu($event, item)" title="More options">
                          <i class="material-symbols-rounded text-sm">more_vert</i>
                        </button>
                      </div>
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
            
            <!-- Empty State -->
            <div v-if="items.length === 0 && !loading" class="text-center py-7">
              <div class="empty-state-icon mb-3 shadow-sm">
                <i class="material-symbols-rounded">folder_open</i>
              </div>
              <h6 class="text-dark font-weight-bold">Empty Directory</h6>
              <p class="text-xs text-secondary mb-3">Upload or create files to get started with your project</p>
              <button class="btn btn-sm bg-gradient-primary px-4 border-radius-lg" @click="triggerUpload">Upload Files</button>
            </div>

            <!-- Loading State -->
            <div v-if="loading" class="text-center py-5">
              <div class="spinner-border text-primary border-3" role="status"></div>
              <p class="text-xs text-secondary mt-3 font-weight-bold">Fetching files...</p>
            </div>

            <!-- Pagination Footer -->
            <div v-if="filteredItems.length > 0" class="d-flex flex-wrap justify-content-between align-items-center p-3 border-top bg-gray-50 border-radius-bottom-lg gap-2">
              <!-- Left: Showing range and Per Page Selector -->
              <div class="d-flex flex-wrap align-items-center gap-3">
                <span class="text-xs text-secondary mb-0">
                  Showing <strong class="text-dark">{{ showingStart }}</strong> to <strong class="text-dark">{{ showingEnd }}</strong> of <strong class="text-dark">{{ filteredItems.length }}</strong> items
                </span>
                
                <div class="d-flex align-items-center gap-1">
                  <label class="text-xxs text-secondary mb-0 text-uppercase font-weight-bold">Rows:</label>
                  <select 
                    v-model.number="itemsPerPage" 
                    @change="onItemsPerPageChange" 
                    class="form-select form-select-sm border shadow-none bg-white py-1 px-2 text-xs border-radius-md"
                    style="width: auto; min-width: 65px; height: 30px;"
                  >
                    <option :value="15">15</option>
                    <option :value="25">25</option>
                    <option :value="50">50</option>
                    <option :value="100">100</option>
                    <option :value="99999">All</option>
                  </select>
                </div>
              </div>

              <!-- Right: Pagination Buttons -->
              <div v-if="totalPages > 1" class="d-flex align-items-center gap-2">
                <ul class="pagination pagination-sm pagination-primary mb-0 gap-1 align-items-center">
                  <!-- First Page -->
                  <li class="page-item" :class="{ disabled: currentPage === 1 }">
                    <button class="page-link border-radius-md border p-0 d-flex align-items-center justify-content-center shadow-none" 
                            style="width: 32px; height: 32px;" 
                            @click="goToPage(1)" 
                            title="First Page" 
                            :disabled="currentPage === 1">
                      <i class="material-symbols-rounded text-sm">first_page</i>
                    </button>
                  </li>
                  <!-- Previous Page -->
                  <li class="page-item" :class="{ disabled: currentPage === 1 }">
                    <button class="page-link border-radius-md border p-0 d-flex align-items-center justify-content-center shadow-none" 
                            style="width: 32px; height: 32px;" 
                            @click="goToPage(currentPage - 1)" 
                            title="Previous Page" 
                            :disabled="currentPage === 1">
                      <i class="material-symbols-rounded text-sm">chevron_left</i>
                    </button>
                  </li>

                  <!-- Numbered Pages with Ellipsis -->
                  <li v-for="(p, index) in displayedPages" :key="index" class="page-item" :class="{ active: p === currentPage, disabled: p === '...' }">
                    <span v-if="p === '...'" class="page-link border-0 text-muted px-2 py-1 text-xs">...</span>
                    <button v-else 
                            class="page-link border-radius-md border p-0 d-flex align-items-center justify-content-center shadow-none text-xs font-weight-bold" 
                            :class="p === currentPage ? 'bg-gradient-primary text-white border-0 shadow-sm' : 'bg-white text-dark'"
                            style="width: 32px; height: 32px;" 
                            @click="goToPage(p)">
                      {{ p }}
                    </button>
                  </li>

                  <!-- Next Page -->
                  <li class="page-item" :class="{ disabled: currentPage === totalPages }">
                    <button class="page-link border-radius-md border p-0 d-flex align-items-center justify-content-center shadow-none" 
                            style="width: 32px; height: 32px;" 
                            @click="goToPage(currentPage + 1)" 
                            title="Next Page" 
                            :disabled="currentPage === totalPages">
                      <i class="material-symbols-rounded text-sm">chevron_right</i>
                    </button>
                  </li>
                  <!-- Last Page -->
                  <li class="page-item" :class="{ disabled: currentPage === totalPages }">
                    <button class="page-link border-radius-md border p-0 d-flex align-items-center justify-content-center shadow-none" 
                            style="width: 32px; height: 32px;" 
                            @click="goToPage(totalPages)" 
                            title="Last Page" 
                            :disabled="currentPage === totalPages">
                      <i class="material-symbols-rounded text-sm">last_page</i>
                    </button>
                  </li>
                </ul>
                <span class="text-xxs text-secondary ms-2 font-weight-bold d-none d-sm-inline">
                  Page {{ currentPage }} of {{ totalPages }}
                </span>
              </div>
            </div>
          </div>

          <!-- Git Management Panel -->
          <div id="git-panel" class="glass-card p-4 shadow-lg mb-4">
            <div class="d-flex flex-wrap justify-content-between align-items-center gap-2 mb-4">
              <div>
                <h5 class="mb-1 font-weight-bolder d-flex align-items-center gap-2">
                  <i class="material-symbols-rounded text-primary">account_tree</i>
                  Git Repository Control
                </h5>
                <p class="text-sm text-secondary mb-0">Manage branches, fetch from remote, commit, and deploy code directly.</p>
              </div>
              <div class="d-flex flex-wrap gap-2">
                <button v-if="gitInfo.available" class="btn btn-sm bg-gradient-info mb-0 border-radius-lg text-white" @click="runGitFetch" :disabled="gitActionLoading">
                  <i class="material-symbols-rounded text-sm me-1" :class="{ 'spin-animation': gitActionLoading }">cloud_sync</i>
                  Fetch Remote
                </button>
                <button v-if="gitInfo.available" class="btn btn-sm bg-gradient-success mb-0 border-radius-lg text-white" @click="runGitPull" :disabled="gitActionLoading">
                  <i class="material-symbols-rounded text-sm me-1" :class="{ 'spin-animation': gitActionLoading }">cloud_download</i>
                  Pull Latest
                </button>
                <button class="btn btn-sm btn-outline-dark mb-0 border-radius-lg d-flex align-items-center gap-1" @click="showGitTokenForm = !showGitTokenForm">
                  <i class="material-symbols-rounded text-sm">key</i>
                  <span>{{ showGitTokenForm ? 'Hide Token' : 'Auth Token' }}</span>
                  <span v-if="gitTokenExists" class="badge badge-xs bg-success rounded-circle ms-1" style="width: 8px; height: 8px; padding: 0;" title="Token Active"></span>
                </button>
                <button class="btn btn-sm bg-gradient-dark mb-0 border-radius-lg" @click="loadGitStatus" :disabled="gitLoading">
                  <i class="material-symbols-rounded text-sm me-1" :class="{ 'spin-animation': gitLoading }">refresh</i>
                  Sync
                </button>
              </div>
            </div>

            <!-- Token Form -->
            <transition name="fade">
              <div v-if="showGitTokenForm" class="bg-gray-100 p-3 border-radius-lg mb-4 border border-white shadow-inner">
                <div class="d-flex justify-content-between align-items-center mb-2">
                  <label class="form-label text-xs font-weight-bolder text-uppercase opacity-7 mb-0">Personal Access Token (GitHub / GitLab / GCP)</label>
                  <span v-if="gitTokenExists" class="badge badge-sm bg-gradient-success">✓ Token Configured</span>
                  <span v-else class="badge badge-sm bg-gradient-secondary">No Token Set</span>
                </div>
                <div class="input-group input-group-outline bg-white border-radius-lg overflow-hidden mb-2">
                  <input v-model="gitTokenInput" :type="showTokenText ? 'text' : 'password'" class="form-control border-0 ps-3" placeholder="ghp_xxxx / GCP token..." />
                  <button class="btn btn-link text-dark mb-0 px-3 border-start" @click="showTokenText = !showTokenText">
                    <i class="material-symbols-rounded text-sm">{{ showTokenText ? 'visibility_off' : 'visibility' }}</i>
                  </button>
                  <button class="btn bg-gradient-primary mb-0 border-radius-0 px-4" @click="saveGitToken" :disabled="gitTokenSaving || !gitTokenInput.trim()">
                    <span v-if="gitTokenSaving" class="spinner-border spinner-border-sm"></span>
                    <span v-else>Save Token</span>
                  </button>
                </div>
                <small class="text-muted d-block">
                  <i class="material-symbols-rounded text-xs align-middle me-1">lock</i>
                  Stored securely on server in <code>.git-token</code> (chmod 600). Used automatically for HTTPS Fetch, Pull, and Push without prompting for credentials.
                </small>
              </div>
            </transition>

            <div v-if="gitInfo.available">
              <!-- Info Cards Row -->
              <div class="row g-3 mb-4">
                <div class="col-md-3 col-sm-6">
                  <div class="p-3 bg-white border-radius-lg shadow-sm border h-100">
                    <p class="text-xs font-weight-bolder text-uppercase opacity-5 mb-1">Active Branch</p>
                    <h6 class="mb-0 text-primary font-weight-bold d-flex align-items-center text-truncate">
                      <i class="material-symbols-rounded text-sm me-1">fork_right</i>
                      {{ gitInfo.branch }}
                    </h6>
                    <span class="badge badge-sm bg-light text-dark border mt-1">
                      {{ gitInfo.branches.length }} local / {{ gitInfo.remoteBranches.length }} remote
                    </span>
                  </div>
                </div>
                <div class="col-md-3 col-sm-6">
                  <div class="p-3 bg-white border-radius-lg shadow-sm border h-100">
                    <p class="text-xs font-weight-bolder text-uppercase opacity-5 mb-1">Working Tree</p>
                    <h6 class="mb-0 font-weight-bold" :class="gitInfo.dirty ? 'text-warning' : 'text-success'">
                      <i class="material-symbols-rounded text-sm me-1">{{ gitInfo.dirty ? 'warning' : 'check_circle' }}</i>
                      {{ gitInfo.dirty ? 'Uncommitted Changes' : 'Clean (Up to date)' }}
                    </h6>
                    <span class="text-xxs text-secondary">{{ gitInfo.statusLines.length }} file(s) changed</span>
                  </div>
                </div>
                <div class="col-md-3 col-sm-6">
                  <div class="p-3 bg-white border-radius-lg shadow-sm border h-100">
                    <p class="text-xs font-weight-bolder text-uppercase opacity-5 mb-1">Last Commit</p>
                    <div v-if="gitInfo.lastCommit" class="text-truncate">
                      <span class="badge badge-xs bg-dark font-monospace me-1">{{ gitInfo.lastCommit.hash }}</span>
                      <span class="text-xs font-weight-bold text-dark" :title="gitInfo.lastCommit.subject">{{ gitInfo.lastCommit.subject }}</span>
                      <p class="text-xxs text-muted mb-0 mt-1">{{ gitInfo.lastCommit.author }} • {{ gitInfo.lastCommit.date }}</p>
                    </div>
                    <div v-else class="text-xs text-muted">No commits yet</div>
                  </div>
                </div>
                <div class="col-md-3 col-sm-6">
                  <div class="p-3 bg-white border-radius-lg shadow-sm border h-100">
                    <p class="text-xs font-weight-bolder text-uppercase opacity-5 mb-1">Authentication</p>
                    <h6 class="mb-0 font-weight-bold" :class="gitTokenExists ? 'text-success' : 'text-secondary'">
                      <i class="material-symbols-rounded text-sm me-1">{{ gitTokenExists ? 'verified_user' : 'no_encryption' }}</i>
                      {{ gitTokenExists ? 'Token Active' : 'No Token Set' }}
                    </h6>
                    <span class="text-xxs text-secondary">Auto-injected for remote ops</span>
                  </div>
                </div>
              </div>

              <!-- Action Controls Row -->
              <div class="row g-3 mb-4">
                <!-- Branch Management Column -->
                <div class="col-lg-6">
                  <div class="p-3 bg-white border-radius-lg border shadow-sm h-100">
                    <div class="d-flex justify-content-between align-items-center mb-2">
                      <label class="form-label text-xs font-weight-bold text-uppercase opacity-7 mb-0">Switch / Checkout Branch</label>
                      <button class="btn btn-link text-primary text-xs p-0 mb-0 font-weight-bold" @click="showNewBranchModal = true">
                        <i class="material-symbols-rounded text-xs align-middle me-1">add_circle</i>
                        New Branch
                      </button>
                    </div>
                    <div class="input-group input-group-outline bg-white border-radius-lg overflow-hidden border shadow-sm mb-3">
                      <select v-model="gitSelectedBranch" class="form-select border-0 ps-3">
                        <optgroup label="📍 Local Branches">
                          <option v-for="b in gitInfo.branches" :key="'local-' + b" :value="b">
                            {{ b }} {{ b === gitInfo.branch ? '(current)' : '' }}
                          </option>
                        </optgroup>
                        <optgroup label="☁️ Remote Branches (from GitHub/GCP)" v-if="gitInfo.remoteBranches && gitInfo.remoteBranches.length">
                          <option v-for="rb in gitInfo.remoteBranches" :key="'remote-' + rb" :value="rb">
                            {{ rb }} {{ gitInfo.branches.includes(rb) ? '(local tracking exists)' : '(remote only)' }}
                          </option>
                        </optgroup>
                      </select>
                      <button class="btn bg-gradient-info mb-0 border-radius-0 px-4" @click="runGitSwitchBranch" :disabled="gitActionLoading || !gitSelectedBranch || gitSelectedBranch === gitInfo.branch">
                        <span v-if="gitActionLoading" class="spinner-border spinner-border-sm me-1"></span>
                        <span v-else>Switch</span>
                      </button>
                    </div>
                    <div class="d-flex flex-wrap gap-2">
                      <button class="btn btn-sm btn-outline-info mb-0 border-radius-lg" @click="runGitFetch" :disabled="gitActionLoading">
                        <i class="material-symbols-rounded text-sm me-1">cloud_sync</i>
                        Fetch All Branches
                      </button>
                      <button class="btn btn-sm btn-outline-success mb-0 border-radius-lg" @click="runGitPull" :disabled="gitActionLoading">
                        <i class="material-symbols-rounded text-sm me-1">south</i>
                        Pull ({{ gitInfo.branch }})
                      </button>
                      <button class="btn btn-sm btn-outline-primary mb-0 border-radius-lg" @click="runGitPush" :disabled="gitActionLoading">
                        <i class="material-symbols-rounded text-sm me-1">north</i>
                        Push ({{ gitInfo.branch }})
                      </button>
                    </div>
                  </div>
                </div>

                <!-- Commit Changes Column -->
                <div class="col-lg-6">
                  <div class="p-3 bg-white border-radius-lg border shadow-sm h-100">
                    <label class="form-label text-xs font-weight-bold text-uppercase opacity-7 mb-2">Stage & Commit Changes</label>
                    <div class="input-group input-group-outline bg-white border-radius-lg overflow-hidden border shadow-sm mb-3">
                      <input v-model="gitCommitMessage" type="text" class="form-control border-0 ps-3" placeholder="Commit message (e.g. Update styles and assets)..." @keyup.enter="runGitCommit" />
                      <button class="btn bg-gradient-primary mb-0 border-radius-0 px-4" @click="runGitCommit" :disabled="!gitCommitMessage.trim() || gitActionLoading">
                        <span v-if="gitActionLoading" class="spinner-border spinner-border-sm me-1"></span>
                        Commit All
                      </button>
                    </div>
                    <small class="text-muted d-block">
                      <i class="material-symbols-rounded text-xs align-middle me-1">info</i>
                      Stages all modified files (<code>git add -A</code>) and creates a commit on the current branch <strong>{{ gitInfo.branch }}</strong>.
                    </small>
                  </div>
                </div>
              </div>

              <!-- Console Output -->
              <div class="git-console-container">
                <div class="d-flex justify-content-between align-items-center mb-2">
                  <p class="text-xs font-weight-bold text-uppercase opacity-7 mb-0">Status & Terminal Output</p>
                  <span class="text-xxs text-secondary">Repo: /var/www/{{ domain }}{{ gitInfo.repoRoot ? '/' + gitInfo.repoRoot : '' }}</span>
                </div>
                <pre class="git-console shadow-inner mb-2">{{ gitInfo.statusLines.join('\n') || 'Working tree clean' }}</pre>
                <transition name="fade">
                  <div v-if="gitLastOutput" class="mt-2">
                    <p class="text-xs font-weight-bold text-uppercase opacity-7 mb-1 text-info">Last Action Result</p>
                    <pre class="git-console border-info text-info shadow-inner" style="background: rgba(17, 205, 239, 0.05); max-height: 180px; overflow-y: auto;">{{ gitLastOutput }}</pre>
                  </div>
                </transition>
              </div>
            </div>

            <!-- No Git Repo State -->
            <div v-else class="text-center py-5 bg-gray-50 border-radius-lg border border-dashed">
              <i class="material-symbols-rounded text-secondary opacity-3 fs-1 mb-3">account_tree</i>
              <h5 class="text-dark font-weight-bold">No Git Repository Detected</h5>
              <p class="text-sm text-secondary px-5">This directory or its parent folders are not initialized with Git. Use the terminal button to <code>git init</code> if needed.</p>
            </div>
          </div>
        </div>
      </div>

      <!-- Modals and Overlays -->

      <!-- Context Menu -->
      <transition name="fade">
        <div v-if="contextMenu.show" class="context-menu" :style="contextMenuStyle" @click.stop>
          <div v-if="contextMenu.item.type === 'file' && contextMenu.item.editable" class="context-menu-item" @click="editFile(contextMenu.item.name); closeContextMenu()">
            <i class="material-symbols-rounded text-sm me-2">edit_note</i> Edit File
          </div>
          <div v-if="contextMenu.item.type === 'file'" class="context-menu-item" @click="downloadFile(contextMenu.item.name); closeContextMenu()">
            <i class="material-symbols-rounded text-sm me-2">download</i> Download
          </div>
          <div class="context-menu-item" @click="openRenameModal(contextMenu.item); closeContextMenu()">
            <i class="material-symbols-rounded text-sm me-2">label</i> Rename
          </div>
          <div class="context-menu-item" @click="openCopyMoveModal(contextMenu.item, 'copy'); closeContextMenu()">
            <i class="material-symbols-rounded text-sm me-2">content_copy</i> Copy to...
          </div>
          <div class="context-menu-item" @click="openCopyMoveModal(contextMenu.item, 'move'); closeContextMenu()">
            <i class="material-symbols-rounded text-sm me-2">drive_file_move</i> Move to...
          </div>
          <div class="context-menu-item" @click="openPermissionsModal(contextMenu.item); closeContextMenu()">
            <i class="material-symbols-rounded text-sm me-2">shield</i> Permissions
          </div>
          <div v-if="itemIsArchive(contextMenu.item)" class="context-menu-item" @click="openExtractModal(contextMenu.item); closeContextMenu()">
            <i class="material-symbols-rounded text-sm me-2">unarchive</i> Extract Here
          </div>
          <div class="context-menu-divider"></div>
          <div class="context-menu-item text-danger" @click="confirmDelete(contextMenu.item); closeContextMenu()">
            <i class="material-symbols-rounded text-sm me-2">delete</i> Delete
          </div>
        </div>
      </transition>

      <!-- Permissions Modal -->
      <div class="modal-backdrop fade show" v-if="showPermissionsModal" @click="showPermissionsModal = false"></div>
      <div class="modal fade show d-block" v-if="showPermissionsModal">
        <div class="modal-dialog modal-dialog-centered">
          <div class="glass-card modal-content border-0 shadow-2xl">
            <div class="modal-header border-0 pb-0">
              <h5 class="modal-title font-weight-bolder">Change Permissions</h5>
              <button type="button" class="btn-close" @click="showPermissionsModal = false"></button>
            </div>
            <div class="modal-body">
              <p class="text-sm text-secondary mb-3">Item: <span class="text-dark font-weight-bold">{{ selectedItem?.name }}</span></p>
              <div class="form-group mb-3">
                <label class="form-label text-xs font-weight-bold">Mode (e.g., 0755)</label>
                <input v-model="newPermissions" type="text" class="form-control form-control-lg border ps-3" placeholder="0755" maxlength="4" />
                <small class="text-muted mt-2 d-block">0755 is standard for folders, 0644 for files.</small>
              </div>
              <div v-if="selectedItem?.type === 'directory'" class="form-check ps-0">
                <div class="form-check form-switch ps-0">
                  <input class="form-check-input ms-0" type="checkbox" v-model="recursivePermissions" id="recursiveCheck">
                  <label class="form-check-label ms-4 text-sm text-dark font-weight-bold" for="recursiveCheck">Apply recursively to contents</label>
                </div>
              </div>
            </div>
            <div class="modal-footer border-0">
              <button class="btn btn-link text-secondary mb-0" @click="showPermissionsModal = false">Cancel</button>
              <button class="btn bg-gradient-primary mb-0 border-radius-lg" @click="changePermissions">Update</button>
            </div>
          </div>
        </div>
      </div>

      <!-- Create New Branch Modal -->
      <div class="modal-backdrop fade show" v-if="showNewBranchModal" @click="showNewBranchModal = false"></div>
      <div class="modal fade show d-block" v-if="showNewBranchModal">
        <div class="modal-dialog modal-dialog-centered">
          <div class="glass-card modal-content border-0">
            <div class="modal-header border-0 pb-0">
              <h5 class="modal-title font-weight-bolder d-flex align-items-center">
                <i class="material-symbols-rounded text-primary me-2">add_circle</i>
                Create New Git Branch
              </h5>
              <button type="button" class="btn-close" @click="showNewBranchModal = false"></button>
            </div>
            <div class="modal-body">
              <p class="text-sm text-secondary mb-3">
                Branch off from current branch: <span class="text-dark font-weight-bold">{{ gitInfo.branch }}</span>
              </p>
              <div class="form-group mb-0">
                <label class="form-label text-xs font-weight-bold">New Branch Name</label>
                <input v-model="newBranchInput" type="text" class="form-control form-control-lg border ps-3" placeholder="feature/user-auth or fix/login" @keyup.enter="runGitCreateBranch" />
                <small class="text-muted mt-2 d-block">Use letters, numbers, hyphens, and slashes.</small>
              </div>
            </div>
            <div class="modal-footer border-0">
              <button class="btn btn-link text-secondary mb-0" @click="showNewBranchModal = false">Cancel</button>
              <button class="btn bg-gradient-primary mb-0" @click="runGitCreateBranch" :disabled="!newBranchInput.trim() || gitActionLoading">
                <span v-if="gitActionLoading" class="spinner-border spinner-border-sm me-1"></span>
                Create & Switch
              </button>
            </div>
          </div>
        </div>
      </div>

      <!-- Rename Modal -->
      <div class="modal-backdrop fade show" v-if="showRenameModal" @click="showRenameModal = false"></div>
      <div class="modal fade show d-block" v-if="showRenameModal">
        <div class="modal-dialog modal-dialog-centered">
          <div class="glass-card modal-content border-0">
            <div class="modal-header border-0 pb-0">
              <h5 class="modal-title font-weight-bolder">Rename Item</h5>
              <button type="button" class="btn-close" @click="showRenameModal = false"></button>
            </div>
            <div class="modal-body">
              <div class="form-group mb-0">
                <label class="form-label text-xs font-weight-bold">New Name</label>
                <input v-model="renameName" type="text" class="form-control form-control-lg border ps-3" @keyup.enter="renameItem" />
              </div>
            </div>
            <div class="modal-footer border-0">
              <button class="btn btn-link text-secondary mb-0" @click="showRenameModal = false">Cancel</button>
              <button class="btn bg-gradient-primary mb-0" @click="renameItem" :disabled="!renameName.trim()">Rename</button>
            </div>
          </div>
        </div>
      </div>

      <!-- Delete Modal -->
      <div class="modal-backdrop fade show" v-if="showDeleteModal" @click="showDeleteModal = false"></div>
      <div class="modal fade show d-block" v-if="showDeleteModal">
        <div class="modal-dialog modal-dialog-centered">
          <div class="glass-card modal-content border-0 shadow-2xl">
            <div class="modal-body text-center py-5">
              <div class="modal-icon mx-auto mb-4" :class="permanentDelete ? 'bg-gradient-danger shadow-danger' : 'bg-gradient-warning shadow-warning'">
                <i class="material-symbols-rounded text-white" style="font-size: 32px;">{{ permanentDelete ? 'delete_forever' : 'delete' }}</i>
              </div>
              <h4 class="font-weight-bolder">{{ permanentDelete ? 'Permanent Deletion' : 'Move to Recycle Bin' }}</h4>
              <p class="text-secondary px-4 mb-3">
                <template v-if="permanentDelete">
                  {{ isBulkDelete ? `Are you sure you want to permanently delete ${selectedItems.length} selected items? This cannot be undone.` : `Delete "${selectedItem?.name}" permanently? This cannot be undone.` }}
                </template>
                <template v-else>
                  {{ isBulkDelete ? `Move ${selectedItems.length} selected items to the Recycle Bin? You can restore them anytime within 30 days.` : `Move "${selectedItem?.name}" to the Recycle Bin? You can restore it anytime within 30 days.` }}
                </template>
              </p>

              <!-- Permanent Delete Checkbox Option -->
              <div class="form-check d-inline-flex align-items-center gap-2 mb-4 text-start bg-gray-100 px-3 py-2 border-radius-lg border">
                <input class="form-check-input mt-0 cursor-pointer" type="checkbox" id="permDeleteCheck" v-model="permanentDelete">
                <label class="form-check-label text-xs text-danger font-weight-bold mb-0 cursor-pointer user-select-none" for="permDeleteCheck">
                  Delete permanently (skip Recycle Bin)
                </label>
              </div>

              <div class="d-flex justify-content-center gap-3">
                <button class="btn btn-link text-secondary mb-0 font-weight-bold" @click="showDeleteModal = false">Cancel</button>
                <button class="btn mb-0 border-radius-lg px-4 shadow-sm d-inline-flex align-items-center gap-1"
                  :class="permanentDelete ? 'bg-gradient-danger shadow-danger text-white' : 'bg-gradient-warning shadow-warning text-dark font-weight-bold'"
                  @click="executeDelete" :disabled="deleteProcessing">
                  <span v-if="deleteProcessing" class="spinner-border spinner-border-sm me-1"></span>
                  <i class="material-symbols-rounded text-sm">{{ permanentDelete ? 'delete_forever' : 'delete_sweep' }}</i>
                  <span>{{ permanentDelete ? 'Delete Forever' : 'Move to Trash' }}</span>
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- Recycle Bin Modal -->
      <div class="modal-backdrop fade show" v-if="showTrashModal" @click="showTrashModal = false"></div>
      <div class="modal fade show d-block" v-if="showTrashModal">
        <div class="modal-dialog modal-dialog-centered modal-xl modal-dialog-scrollable">
          <div class="glass-card modal-content border-0 shadow-2xl overflow-hidden" style="max-height: 90vh;">
            <div class="modal-header border-bottom p-3 d-flex justify-content-between align-items-center bg-white">
              <div class="d-flex align-items-center">
                <div class="icon-shape icon-sm bg-gradient-danger shadow-danger text-center border-radius-lg me-2 d-flex align-items-center justify-content-center">
                  <i class="material-symbols-rounded text-white text-sm">delete_sweep</i>
                </div>
                <div>
                  <h5 class="font-weight-bolder mb-0">Recycle Bin</h5>
                  <p class="text-xxs text-secondary mb-0">
                    {{ trashItems.length }} item(s) • {{ trashTotalSize }} • Automatically purged after 30 days
                  </p>
                </div>
              </div>
              <div class="d-flex align-items-center gap-2">
                <button v-if="trashItems.length > 0" class="btn btn-sm btn-outline-danger mb-0 d-flex align-items-center gap-1" @click="confirmEmptyTrash" :disabled="trashActionLoading">
                  <i class="material-symbols-rounded text-sm">delete_forever</i>
                  <span>Empty Recycle Bin</span>
                </button>
                <button class="btn btn-sm btn-link text-secondary mb-0 p-1" @click="showTrashModal = false">
                  <i class="material-symbols-rounded text-lg">close</i>
                </button>
              </div>
            </div>

            <div class="modal-body p-3 bg-gray-50">
              <!-- Search bar inside trash -->
              <div v-if="trashItems.length > 0" class="mb-3 d-flex flex-wrap align-items-center justify-content-between gap-3">
                <div class="input-group input-group-sm bg-white border-radius-lg border px-2 shadow-sm" style="max-width: 320px;">
                  <span class="input-group-text bg-transparent border-0 pe-1"><i class="material-symbols-rounded text-sm text-secondary">search</i></span>
                  <input type="text" v-model="trashSearch" class="form-control border-0 ps-1 text-xs" placeholder="Filter trashed items...">
                  <button v-if="trashSearch" class="btn btn-link text-secondary p-0 mb-0" @click="trashSearch = ''"><i class="material-symbols-rounded text-xs">close</i></button>
                </div>
                <div v-if="selectedTrashIds.length > 0" class="d-flex align-items-center gap-2">
                  <span class="text-xs font-weight-bold text-dark">{{ selectedTrashIds.length }} selected</span>
                  <button class="btn btn-xs bg-gradient-success mb-0 d-flex align-items-center gap-1 shadow-sm" @click="restoreSelectedTrash" :disabled="trashActionLoading">
                    <i class="material-symbols-rounded text-xs">settings_backup_restore</i>
                    <span>Restore Selected</span>
                  </button>
                  <button class="btn btn-xs bg-gradient-danger mb-0 d-flex align-items-center gap-1 shadow-sm" @click="deleteSelectedTrashPermanently" :disabled="trashActionLoading">
                    <i class="material-symbols-rounded text-xs">delete_forever</i>
                    <span>Delete Forever</span>
                  </button>
                </div>
              </div>

              <!-- Loading State -->
              <div v-if="loadingTrash" class="text-center py-5">
                <div class="spinner-border text-primary mb-2" role="status"></div>
                <p class="text-xs text-secondary mb-0">Loading Recycle Bin...</p>
              </div>

              <!-- Empty State -->
              <div v-else-if="filteredTrashItems.length === 0" class="text-center py-5 bg-white border-radius-xl border border-dashed my-2">
                <div class="icon-shape icon-lg bg-gray-100 text-secondary mx-auto mb-3 border-radius-xl d-flex align-items-center justify-content-center">
                  <i class="material-symbols-rounded text-2xl opacity-6">recycling</i>
                </div>
                <h6 class="font-weight-bold text-dark mb-1">Recycle Bin is empty</h6>
                <p class="text-xs text-secondary mb-0">Deleted files and folders are safely stored here for up to 30 days before being purged.</p>
              </div>

              <!-- Trash Items Table -->
              <div v-else class="table-responsive bg-white border-radius-xl shadow-sm border">
                <table class="table align-items-center mb-0">
                  <thead class="bg-gray-100">
                    <tr>
                      <th class="ps-3 py-2 text-uppercase text-secondary text-xxs font-weight-bolder" style="width: 40px;">
                        <input type="checkbox" class="form-check-input cursor-pointer" :checked="isAllTrashSelected" @change="toggleSelectAllTrash">
                      </th>
                      <th class="ps-2 text-uppercase text-secondary text-xxs font-weight-bolder">Item Name</th>
                      <th class="text-uppercase text-secondary text-xxs font-weight-bolder">Original Location</th>
                      <th class="text-uppercase text-secondary text-xxs font-weight-bolder">Size</th>
                      <th class="text-uppercase text-secondary text-xxs font-weight-bolder">Deleted</th>
                      <th class="text-center text-uppercase text-secondary text-xxs font-weight-bolder pe-3">Actions</th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr v-for="tItem in filteredTrashItems" :key="tItem.id" class="cursor-pointer hover-bg-gray-50">
                      <td class="ps-3 py-2">
                        <input type="checkbox" class="form-check-input cursor-pointer" :value="tItem.id" v-model="selectedTrashIds">
                      </td>
                      <td class="ps-2">
                        <div class="d-flex align-items-center">
                          <i class="material-symbols-rounded text-lg me-2" :class="tItem.is_directory ? 'text-warning' : 'text-primary'">
                            {{ tItem.is_directory ? 'folder' : 'draft' }}
                          </i>
                          <span class="text-xs font-weight-bold text-dark text-truncate" style="max-width: 220px;" :title="tItem.original_name">
                            {{ tItem.original_name }}
                          </span>
                        </div>
                      </td>
                      <td>
                        <span class="text-xxs text-secondary font-monospace text-truncate d-inline-block" style="max-width: 280px;" :title="tItem.original_path">
                          {{ tItem.original_path }}
                        </span>
                      </td>
                      <td>
                        <span class="text-xs text-secondary">{{ tItem.size_formatted }}</span>
                      </td>
                      <td>
                        <span class="text-xs text-secondary" :title="tItem.deleted_at_exact">{{ tItem.deleted_at }}</span>
                      </td>
                      <td class="text-center pe-3">
                        <div class="d-flex align-items-center justify-content-center gap-1">
                          <button class="btn btn-xs btn-outline-success mb-0 d-inline-flex align-items-center gap-1" @click="restoreTrashItem(tItem)" :disabled="trashActionLoading" title="Restore to original location">
                            <i class="material-symbols-rounded text-xs">settings_backup_restore</i>
                            <span>Restore</span>
                          </button>
                          <button class="btn btn-xs btn-outline-danger mb-0 d-inline-flex align-items-center gap-1" @click="deleteTrashPermanentlyItem(tItem)" :disabled="trashActionLoading" title="Delete permanently">
                            <i class="material-symbols-rounded text-xs">delete_forever</i>
                          </button>
                        </div>
                      </td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </div>

            <div class="modal-footer p-2 bg-white border-top d-flex justify-content-between align-items-center">
              <span class="text-xxs text-muted ps-2">
                <i class="material-symbols-rounded text-xs me-1 align-middle text-info">info</i>
                Restoring an item puts it back in its original path. If an item already exists with that name, it restores as a copy with a timestamp.
              </span>
              <button class="btn btn-sm btn-secondary mb-0" @click="showTrashModal = false">Close</button>
            </div>
          </div>
        </div>
      </div>

      <!-- Copy/Move Modal -->
      <div class="modal-backdrop fade show" v-if="showCopyMoveModal" @click="closeCopyMoveModal"></div>
      <div class="modal fade show d-block" v-if="showCopyMoveModal">
        <div class="modal-dialog modal-dialog-centered">
          <div class="glass-card modal-content border-0">
            <div class="modal-header border-0 pb-0">
              <h5 class="modal-title font-weight-bolder">{{ copyMoveAction === 'copy' ? 'Copy' : 'Move' }} Item(s)</h5>
              <button type="button" class="btn-close" @click="closeCopyMoveModal"></button>
            </div>
            <div class="modal-body">
              <p class="text-sm text-secondary mb-3">Target: <span class="text-dark font-weight-bold">{{ copyMoveItem?.name }}</span></p>
              <div class="form-group mb-0">
                <label class="form-label text-xs font-weight-bold">Destination Path (relative to domain root)</label>
                <div class="input-group input-group-outline bg-white border border-radius-lg overflow-hidden">
                  <span class="input-group-text border-0 bg-light"><i class="material-symbols-rounded text-sm">folder</i></span>
                  <input ref="copyMoveInput" v-model="copyMoveDestination" type="text" class="form-control border-0 ps-2" placeholder="e.g., public/images" @keyup.enter="executeCopyMove" />
                </div>
                <small class="text-muted mt-2 d-block">Leave empty to {{ copyMoveAction }} to the website root directory.</small>
              </div>
            </div>
            <div class="modal-footer border-0">
              <button class="btn btn-link text-secondary mb-0" @click="closeCopyMoveModal">Cancel</button>
              <button :class="['btn', copyMoveAction === 'copy' ? 'bg-gradient-info' : 'bg-gradient-warning', 'mb-0']" @click="executeCopyMove" :disabled="copyMoveProcessing">
                <span v-if="copyMoveProcessing" class="spinner-border spinner-border-sm me-2"></span>
                {{ copyMoveAction === 'copy' ? 'Copy Now' : 'Move Now' }}
              </button>
            </div>
          </div>
        </div>
      </div>

      <!-- Extract Archive Modal -->
      <div v-if="showExtractModal" class="modal-backdrop fade show" @click="showExtractModal = false"></div>
      <div v-if="showExtractModal" class="modal fade show d-block">
        <div class="modal-dialog modal-dialog-centered">
          <div class="glass-card modal-content border-0">
            <div class="modal-header border-0 pb-0">
              <h5 class="modal-title font-weight-bolder">
                <i class="material-symbols-rounded text-primary me-2 align-middle">unarchive</i>
                Extract Archive
              </h5>
              <button type="button" class="btn-close" @click="showExtractModal = false"></button>
            </div>
            <div class="modal-body pt-3">
              <p class="text-sm text-muted mb-3">
                Extracting: <span class="font-weight-bold text-dark">{{ extractItem?.name }}</span>
              </p>
              <div>
                <label class="form-label text-xs font-weight-bold">Destination Path (relative to domain root)</label>
                <div class="input-group input-group-outline bg-white border border-radius-lg overflow-hidden">
                  <span class="input-group-text border-0 bg-light"><i class="material-symbols-rounded text-sm">folder</i></span>
                  <input v-model="extractDestination" type="text" class="form-control border-0 ps-2" placeholder="Leave empty to extract here" @keyup.enter="executeExtract" />
                </div>
                <small class="text-muted mt-2 d-block">Leave empty to extract in the current directory.</small>
              </div>
            </div>
            <div class="modal-footer border-0">
              <button class="btn btn-link text-secondary mb-0" @click="showExtractModal = false">Cancel</button>
              <button class="btn bg-gradient-success mb-0" @click="executeExtract" :disabled="extractProcessing">
                <span v-if="extractProcessing" class="spinner-border spinner-border-sm me-2"></span>
                {{ extractProcessing ? 'Extracting...' : 'Extract Now' }}
              </button>
            </div>
          </div>
        </div>
      </div>

      <!-- Create File/Folder -->
      <div v-if="showCreateFileModal" class="modal-backdrop fade show" @click="showCreateFileModal = false"></div>
      <div v-if="showCreateFileModal" class="modal fade show d-block">
        <div class="modal-dialog modal-dialog-centered">
          <div class="glass-card modal-content border-0">
            <div class="modal-header border-0 pb-0">
              <h5 class="modal-title font-weight-bolder">New File</h5>
              <button type="button" class="btn-close" @click="showCreateFileModal = false"></button>
            </div>
            <div class="modal-body pt-3">
              <div class="input-group input-group-outline bg-white border border-radius-lg overflow-hidden mb-2">
                <span class="input-group-text border-0 bg-light"><i class="material-symbols-rounded text-sm text-primary">description</i></span>
                <input ref="createFileInput" v-model="newFileName" type="text" class="form-control border-0 ps-2" placeholder="filename.php" @keyup.enter="createFile" />
              </div>
              <small class="text-muted">Enter the name including extension.</small>
            </div>
            <div class="modal-footer border-0">
              <button class="btn bg-gradient-primary w-100 mb-0 border-radius-lg" @click="createFile" :disabled="!newFileName.trim()">Create File</button>
            </div>
          </div>
        </div>
      </div>

      <div v-if="showCreateDirModal" class="modal-backdrop fade show" @click="showCreateDirModal = false"></div>
      <div v-if="showCreateDirModal" class="modal fade show d-block">
        <div class="modal-dialog modal-dialog-centered">
          <div class="glass-card modal-content border-0">
            <div class="modal-header border-0 pb-0">
              <h5 class="modal-title font-weight-bolder">New Folder</h5>
              <button type="button" class="btn-close" @click="showCreateDirModal = false"></button>
            </div>
            <div class="modal-body pt-3">
              <div class="input-group input-group-outline bg-white border border-radius-lg overflow-hidden mb-2">
                <span class="input-group-text border-0 bg-light"><i class="material-symbols-rounded text-sm text-info">create_new_folder</i></span>
                <input ref="createFolderInput" v-model="newDirName" type="text" class="form-control border-0 ps-2" placeholder="folder-name" @keyup.enter="createDirectory" />
              </div>
              <small class="text-muted">Folder name (no spaces recommended).</small>
            </div>
            <div class="modal-footer border-0">
              <button class="btn bg-gradient-info w-100 mb-0 border-radius-lg" @click="createDirectory" :disabled="!newDirName.trim()">Create Folder</button>
            </div>
          </div>
        </div>
      </div>

      <!-- Fullscreen Ace Editor Teleported to Body -->
      <Teleport to="body">
        <transition name="fade">
          <div v-if="showEditorModal" class="fullscreen-editor-overlay">
          <div class="editor-header px-4 py-3 bg-dark d-flex align-items-center justify-content-between">
            <div class="d-flex align-items-center">
              <i class="material-symbols-rounded text-white me-2">edit_note</i>
              <span class="text-white font-weight-bold">{{ editingFile }}</span>
              <span class="badge badge-sm bg-primary ms-3">{{ detectedMode }}</span>
              <span v-if="fileIsReadOnly" class="badge badge-sm bg-warning text-dark ms-2 font-weight-bold">
                <i class="material-symbols-rounded text-xs align-middle me-1">lock</i>Read-Only Preview
              </span>
            </div>
            <div class="d-flex gap-2">
              <button v-if="detectedMode === 'json'" class="btn btn-sm btn-outline-info mb-0" @click="formatContent">
                <i class="material-symbols-rounded text-sm me-1">format_align_left</i>
                Format
              </button>
              <button class="btn btn-sm btn-success mb-0" @click="saveFile" :disabled="saving || fileIsReadOnly" :title="fileIsReadOnly ? 'Saving disabled for large preview files' : 'Save Changes'">
                <i class="material-symbols-rounded text-sm me-1">{{ saving ? 'sync' : 'save' }}</i>
                {{ saving ? 'Saving...' : 'Save Changes' }}
              </button>
              <button class="btn btn-sm btn-outline-light mb-0" @click="closeEditorConfirm">
                <i class="material-symbols-rounded text-sm me-1">close</i>
                Close
              </button>
            </div>
          </div>
          <!-- Large File / Truncated Warning Banner -->
          <div v-if="fileIsTruncated" class="bg-warning-subtle border-bottom border-warning px-4 py-2 d-flex align-items-center justify-content-between text-xs font-weight-bold text-dark">
            <div class="d-flex align-items-center">
              <i class="material-symbols-rounded text-sm text-warning me-2">info</i>
              <span>{{ fileTruncatedMessage }}</span>
            </div>
            <span class="badge badge-xs bg-warning text-dark text-uppercase">Preview Mode</span>
          </div>
          <!-- Floating Toast Alert inside Editor -->
          <transition name="fade">
            <div v-if="alert.show" class="editor-toast-alert shadow-lg" :class="alert.type === 'success' ? 'bg-success' : 'bg-danger'">
              <i class="material-symbols-rounded text-white me-2">
                {{ alert.type === 'success' ? 'check_circle' : 'error' }}
              </i>
              <span class="text-white font-weight-bold">{{ alert.message }}</span>
            </div>
          </transition>
          <div id="ace-editor-container" class="flex-grow-1"></div>
        </div>
      </transition>
    </Teleport>

      <!-- Unsaved Changes Warning Modal -->
      <div class="modal-backdrop fade show" v-if="showUnsavedConfirmModal" @click="showUnsavedConfirmModal = false" style="z-index: 10050;"></div>
      <div class="modal fade show d-block" v-if="showUnsavedConfirmModal" style="z-index: 10051;">
        <div class="modal-dialog modal-dialog-centered">
          <div class="glass-card modal-content border-0 shadow-2xl bg-white">
            <div class="modal-body text-center py-5">
              <div class="modal-icon bg-gradient-warning mx-auto mb-4 shadow-warning d-flex align-items-center justify-content-center border-radius-xl" style="width: 64px; height: 64px; margin: 0 auto;">
                <i class="material-symbols-rounded text-white" style="font-size: 32px;">warning</i>
              </div>
              <h4 class="font-weight-bolder text-dark">Unsaved Changes</h4>
              <p class="text-secondary px-4 mb-4">
                You have unsaved changes in your file editor. Are you sure you want to close? Your modifications will be lost.
              </p>
              <div class="d-flex justify-content-center gap-3">
                <button class="btn btn-link text-secondary mb-0 font-weight-bold" @click="showUnsavedConfirmModal = false">Keep Editing</button>
                <button class="btn bg-gradient-warning mb-0 border-radius-lg px-4 shadow-warning text-white" @click="showUnsavedConfirmModal = false; closeEditor()">
                  Discard & Close
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- Keyboard Shortcuts Help Modal -->
      <div class="modal-backdrop fade show" v-if="showShortcutsHelp" @click="showShortcutsHelp = false" style="z-index: 10050;"></div>
      <div class="modal fade show d-block" v-if="showShortcutsHelp" style="z-index: 10051;">
        <div class="modal-dialog modal-dialog-centered">
          <div class="glass-card modal-content border-0 shadow-2xl bg-white p-4">
            <div class="modal-header border-0 pb-0">
              <h5 class="modal-title font-weight-bolder text-dark d-flex align-items-center">
                <i class="material-symbols-rounded text-primary align-middle me-2">keyboard</i>
                Keyboard Shortcuts Guide
              </h5>
              <button type="button" class="btn-close" @click="showShortcutsHelp = false" style="filter: invert(1);"></button>
            </div>
            <div class="modal-body py-3">
              <div class="shortcuts-grid">
                <div class="d-flex justify-content-between align-items-center mb-2 py-1 border-bottom">
                  <span class="text-sm font-weight-bold text-dark">Rename Item</span>
                  <kbd class="badge bg-light text-dark font-monospace border shadow-sm">F2</kbd>
                </div>
                <div class="d-flex justify-content-between align-items-center mb-2 py-1 border-bottom">
                  <span class="text-sm font-weight-bold text-dark">Refresh File List</span>
                  <kbd class="badge bg-light text-dark font-monospace border shadow-sm">F5</kbd>
                </div>
                <div class="d-flex justify-content-between align-items-center mb-2 py-1 border-bottom">
                  <span class="text-sm font-weight-bold text-dark">Delete Selected Items</span>
                  <kbd class="badge bg-light text-dark font-monospace border shadow-sm">Delete</kbd>
                </div>
                <div class="d-flex justify-content-between align-items-center mb-2 py-1 border-bottom">
                  <span class="text-sm font-weight-bold text-dark">Go Up Directory Level</span>
                  <kbd class="badge bg-light text-dark font-monospace border shadow-sm">Backspace</kbd>
                </div>
                <div class="d-flex justify-content-between align-items-center mb-2 py-1 border-bottom">
                  <span class="text-sm font-weight-bold text-dark">Select All Items</span>
                  <kbd class="badge bg-light text-dark font-monospace border shadow-sm">Ctrl + A</kbd>
                </div>
                <div class="d-flex justify-content-between align-items-center mb-2 py-1 border-bottom">
                  <span class="text-sm font-weight-bold text-dark">Copy Items to Clipboard</span>
                  <kbd class="badge bg-light text-dark font-monospace border shadow-sm">Ctrl + C</kbd>
                </div>
                <div class="d-flex justify-content-between align-items-center mb-2 py-1 border-bottom">
                  <span class="text-sm font-weight-bold text-dark">Cut Items to Clipboard</span>
                  <kbd class="badge bg-light text-dark font-monospace border shadow-sm">Ctrl + X</kbd>
                </div>
                <div class="d-flex justify-content-between align-items-center mb-2 py-1 border-bottom">
                  <span class="text-sm font-weight-bold text-dark">Paste from Clipboard</span>
                  <kbd class="badge bg-light text-dark font-monospace border shadow-sm">Ctrl + V</kbd>
                </div>
                <div class="d-flex justify-content-between align-items-center mb-2 py-1 border-bottom">
                  <span class="text-sm font-weight-bold text-dark">Deselect All / Close Modals</span>
                  <kbd class="badge bg-light text-dark font-monospace border shadow-sm">Escape</kbd>
                </div>
                <div class="d-flex justify-content-between align-items-center mb-2 py-1 border-bottom">
                  <span class="text-sm font-weight-bold text-dark">Save inside Editor</span>
                  <kbd class="badge bg-light text-dark font-monospace border shadow-sm">Ctrl + S</kbd>
                </div>
                <div class="d-flex justify-content-between align-items-center mb-2 py-1 border-bottom">
                  <span class="text-sm font-weight-bold text-dark">Search inside Editor</span>
                  <kbd class="badge bg-light text-dark font-monospace border shadow-sm">Ctrl + F</kbd>
                </div>
                <div class="d-flex justify-content-between align-items-center mb-0 py-1">
                  <span class="text-sm font-weight-bold text-dark">Toggle Keyboard Helper</span>
                  <kbd class="badge bg-light text-dark font-monospace border shadow-sm">F1 or ?</kbd>
                </div>
              </div>
            </div>
            <div class="modal-footer border-0 pt-0">
              <button class="btn bg-gradient-primary w-100 mb-0 border-radius-lg text-white" @click="showShortcutsHelp = false">Got it!</button>
            </div>
          </div>
        </div>
      </div>

      <!-- Uploading Modal -->
      <div v-if="uploading" class="modal-backdrop fade show"></div>
      <div v-if="uploading" class="modal fade show d-block">
        <div class="modal-dialog modal-sm modal-dialog-centered">
          <div class="glass-card modal-content border-0 text-center p-4">
            <div class="spinner-border text-primary mx-auto mb-3" role="status"></div>
            <h6 class="font-weight-bolder">
              {{ uploadProgress === 100 ? 'Scanning for viruses...' : 'Uploading Files' }}
            </h6>
            <p class="text-xs text-secondary mb-3">{{ uploadFileName }}</p>
            <div class="progress mb-2" style="height: 6px;">
              <div class="progress-bar bg-gradient-primary" :style="{ width: uploadProgress + '%' }"></div>
            </div>
            <span class="text-xxs font-weight-bold text-dark d-block">
              {{ uploadProgress === 100 ? 'Analyzing file contents...' : uploadProgress + '%' }}
            </span>
            <button class="btn btn-sm btn-link text-danger mt-3 mb-0" @click="cancelUpload">Cancel Upload</button>
          </div>
        </div>
      </div>

      <!-- Drop Zone Overlay -->
      <teleport to="body">
        <transition name="fade">
          <div v-if="isDragging" class="upload-drop-zone-overlay">
            <div class="drop-zone-content">
              <div class="drop-zone-icon-box mb-4 shadow-lg scale-up">
                <i class="material-symbols-rounded text-white" style="font-size: 48px;">upload_file</i>
              </div>
              <h2 class="text-white font-weight-bolder">Release to Upload</h2>
              <p class="text-white opacity-8">Dropping into: <span class="font-weight-bold">/{{ currentPath || 'root' }}</span></p>
            </div>
          </div>
        </transition>
      </teleport>

    </div>

    <!-- Web Terminal -->
    <WebTerminal ref="webTerminalRef" :domain="domain" :currentPath="currentPath" @refresh-files="() => loadFiles(true)" />
  </MainLayout>
</template>

<script setup>
import MainLayout from '@/Layouts/MainLayout.vue'
import WebTerminal from '@/Components/WebTerminal.vue'
import { ref, onMounted, onUnmounted, computed, nextTick, watch } from 'vue'
import axios from 'axios'
import { Head, router } from '@inertiajs/vue3'
import ace from 'ace-builds'

// Import Ace components
import 'ace-builds/src-noconflict/mode-php'
import 'ace-builds/src-noconflict/mode-javascript'
import 'ace-builds/src-noconflict/mode-html'
import 'ace-builds/src-noconflict/mode-css'
import 'ace-builds/src-noconflict/mode-json'
import 'ace-builds/src-noconflict/mode-sh'
import 'ace-builds/src-noconflict/mode-sql'
import 'ace-builds/src-noconflict/mode-python'
import 'ace-builds/src-noconflict/mode-markdown'
import 'ace-builds/src-noconflict/mode-yaml'
import 'ace-builds/src-noconflict/theme-monokai'
import 'ace-builds/src-noconflict/ext-language_tools'
import 'ace-builds/src-noconflict/ext-searchbox'
import { usePage } from '@inertiajs/vue3'

const page = usePage()
const userId = computed(() => page.props.auth?.user?.id || 'guest')

const props = defineProps({
  domain: String,
  initialPath: String,
  scope: {
    type: String,
    default: 'domain'
  },
  displayScope: {
    type: String,
    default: ''
  },
  userScope: {
    type: String,
    default: 'domain'
  },
  allowedScopes: {
    type: Array,
    default: () => ['domain']
  },
  availableDomains: {
    type: Array,
    default: () => []
  },
  trashCount: {
    type: Number,
    default: 0
  }
})

const webTerminalRef = ref(null)
const searchInput = ref(null)
const lastSelected = ref(null)
const items = ref([])
const searchQuery = ref('')

// Jump to Website Dropdown State
const domainDropdownOpen = ref(false)
const domainSearchQuery = ref('')
const domainDropdownRef = ref(null)

// Search Type Dropdown State
const searchTypeDropdownOpen = ref(false)
const searchTypeRef = ref(null)

const toggleDomainDropdown = () => {
  domainDropdownOpen.value = !domainDropdownOpen.value
  if (domainDropdownOpen.value) {
    domainSearchQuery.value = ''
  }
}

const closeDomainDropdown = (e) => {
  if (domainDropdownRef.value && !domainDropdownRef.value.contains(e.target)) {
    domainDropdownOpen.value = false
  }
  if (searchTypeRef.value && !searchTypeRef.value.contains(e.target)) {
    searchTypeDropdownOpen.value = false
  }
}

const filteredAvailableDomains = computed(() => {
  if (!props.availableDomains) return []
  if (!domainSearchQuery.value) return props.availableDomains
  const q = domainSearchQuery.value.toLowerCase().trim()
  return props.availableDomains.filter(d => d.toLowerCase().includes(q))
})
const currentPage = ref(1)
const savedItemsPerPage = typeof window !== 'undefined' ? Number(localStorage.getItem('nimbus_fm_items_per_page')) : null
const itemsPerPage = ref(savedItemsPerPage && savedItemsPerPage > 0 ? savedItemsPerPage : 25)
const currentPath = ref(props.initialPath || '')
const breadcrumbs = ref([])
const loading = ref(false)
const saving = ref(false)
const showHidden = ref(false)
const deepSearch = ref(false)
const searchType = ref('filename')
const isSearching = ref(false)
const searchResults = ref([])
const gitLoading = ref(false)
const gitActionLoading = ref(false)
const gitCommitMessage = ref('')
const gitStashMessage = ref('')
const gitSelectedBranch = ref('')
const gitLastOutput = ref('')
const gitInfo = ref({
  available: false,
  message: '',
  repoRoot: '',
  branch: '',
  branches: [],
  remoteBranches: [],
  allBranches: [],
  lastCommit: null,
  hasToken: false,
  statusLines: [],
  stashes: [],
  dirty: false
})
const showNewBranchModal = ref(false)
const newBranchInput = ref('')

// Git token state
const showGitTokenForm = ref(false)
const gitTokenInput = ref('')
const gitTokenSaving = ref(false)
const gitTokenExists = ref(false)
const showTokenText = ref(false)

// drag and drop state
const isDragging = ref(false)
const dragCounter = ref(0) 

const selectedItems = ref([]) 
const allSelected = ref(false)

const showCreateFileModal = ref(false)
const showCreateDirModal = ref(false)
const showRenameModal = ref(false)
const showDeleteModal = ref(false)
const isBulkDelete = ref(false)
const deleteProcessing = ref(false)
const permanentDelete = ref(false)

// Recycle Bin state
const showTrashModal = ref(false)
const trashItems = ref([])
const trashTotalCount = ref(props.trashCount || 0)
const trashTotalSize = ref('0 B')
const loadingTrash = ref(false)
const trashActionLoading = ref(false)
const trashSearch = ref('')
const selectedTrashIds = ref([])
const showEditorModal = ref(false)
const showUnsavedConfirmModal = ref(false)
const showShortcutsHelp = ref(false)
const showPermissionsModal = ref(false)
const showCopyMoveModal = ref(false)

const newFileName = ref('')
const newDirName = ref('')
const renameName = ref('')
const selectedItem = ref(null)
const editingFile = ref('')
const fileContent = ref('')
const originalFileContent = ref('')
const detectedMode = ref('text')
const fileIsTruncated = ref(false)
const fileTruncatedMessage = ref('')
const fileIsReadOnly = ref(false)
let aceEditor = null
const fileInput = ref(null)
const newPermissions = ref('')
const recursivePermissions = ref(false)

// Upload progress state
const uploading = ref(false)
const uploadProgress = ref(0)
const uploadFileName = ref('')
const uploadController = ref(null)

// Copy/Move modal state
const copyMoveItem = ref(null)
const copyMoveAction = ref('copy')
const copyMoveDestination = ref('')
const copyMoveProcessing = ref(false)
const copyMoveInput = ref(null)
const isBulkCopyMove = ref(false)
const bulkCopyMoveItems = ref([])

// Clipboard state for Ctrl+C / Ctrl+X / Ctrl+V
const clipboard = ref({ items: [], action: '', sourcePath: '' })

// Extract modal state
const showExtractModal = ref(false)
const extractItem = ref(null)
const extractDestination = ref('')
const extractProcessing = ref(false)

const contextMenu = ref({
  show: false,
  x: 0,
  y: 0,
  item: null
})

const alert = ref({
  show: false,
  type: 'success',
  message: ''
})

// Computed
const hasSelected = computed(() => selectedItems.value.length > 0)

const filteredItems = computed(() => {
  if (isSearching.value) return searchResults.value
  
  if (!searchQuery.value) return items.value
  const q = searchQuery.value.toLowerCase()
  return items.value.filter(item => 
    item.name.toLowerCase().includes(q) || 
    (item.extension && item.extension.toLowerCase().includes(q))
  )
})

const totalPages = computed(() => Math.max(1, Math.ceil(filteredItems.value.length / itemsPerPage.value)))
const paginationStart = computed(() => (currentPage.value - 1) * itemsPerPage.value)
const paginationEnd = computed(() => currentPage.value * itemsPerPage.value)

const showingStart = computed(() => {
  if (filteredItems.value.length === 0) return 0
  return paginationStart.value + 1
})

const showingEnd = computed(() => {
  return Math.min(paginationEnd.value, filteredItems.value.length)
})

const displayedPages = computed(() => {
  const total = totalPages.value
  const current = currentPage.value

  if (total <= 7) {
    return Array.from({ length: total }, (_, i) => i + 1)
  }

  const pages = []
  const left = Math.max(1, current - 2)
  const right = Math.min(total, current + 2)

  for (let i = left; i <= right; i++) {
    pages.push(i)
  }

  if (left > 1) {
    if (left > 2) pages.unshift('...')
    pages.unshift(1)
  }

  if (right < total) {
    if (right < total - 1) pages.push('...')
    pages.push(total)
  }

  return pages
})

const goToPage = (p) => {
  if (p === '...' || p < 1 || p > totalPages.value || p === currentPage.value) return
  currentPage.value = p
}

const onItemsPerPageChange = () => {
  currentPage.value = 1
  localStorage.setItem('nimbus_fm_items_per_page', itemsPerPage.value)
}

const paginatedItems = computed(() => {
  return filteredItems.value.slice(paginationStart.value, paginationEnd.value)
})

const contextMenuStyle = computed(() => {
  if (!contextMenu.value.show) return {}

  const menuWidth = 200
  const menuHeight = 350
  const windowWidth = window.innerWidth
  const windowHeight = window.innerHeight

  let x = contextMenu.value.x
  let y = contextMenu.value.y

  if (x + menuWidth > windowWidth) {
    x = windowWidth - menuWidth - 10
  }
  if (y + menuHeight > windowHeight) {
    y = windowHeight - menuHeight - 10
  }

  return {
    top: `${y}px`,
    left: `${x}px`
  }
})

const handlePopState = (event) => {
  const urlParams = new URLSearchParams(window.location.search)
  const path = urlParams.get('path') || ''
  currentPath.value = path
  loadFiles()
}

onMounted(() => {
  // Restore per-user hidden files preference
  const savedHidden = localStorage.getItem(`nimbus_showHidden_${userId.value}`)
  if (savedHidden === 'true') {
    showHidden.value = true
  }
  
  // Sync currentPath from URL query parameter initially if initialPath is empty but URL has query
  const urlParams = new URLSearchParams(window.location.search)
  const urlPath = urlParams.get('path') || ''
  currentPath.value = urlPath || props.initialPath || ''
  const fileToOpen = urlParams.get('file') || urlParams.get('open')

  loadFiles().then(() => {
    if (fileToOpen) {
      editFile(fileToOpen)
    }
  })
  checkGitToken()
  window.addEventListener('keydown', handleKeyboardShortcuts)
  window.addEventListener('popstate', handlePopState)

  // Viewport drag and drop listeners
  window.addEventListener('dragenter', handleWindowDragEnter)
  window.addEventListener('dragover', handleWindowDragOver)
  window.addEventListener('dragleave', handleWindowDragLeave)
  window.addEventListener('drop', handleWindowDrop)
  document.addEventListener('click', closeDomainDropdown)
})

onUnmounted(() => {
  window.removeEventListener('keydown', handleKeyboardShortcuts)
  window.removeEventListener('popstate', handlePopState)

  window.removeEventListener('dragenter', handleWindowDragEnter)
  window.removeEventListener('dragover', handleWindowDragOver)
  window.removeEventListener('dragleave', handleWindowDragLeave)
  window.removeEventListener('drop', handleWindowDrop)
  document.removeEventListener('click', closeDomainDropdown)
})

const onToggleHidden = () => {
  localStorage.setItem(`nimbus_showHidden_${userId.value}`, showHidden.value)
  loadFiles()
}

const handleKeyboardShortcuts = (e) => {
  // Global Ctrl + S: Save file in File Manager (if editor modal is open)
  if (e.ctrlKey && e.key === 's' && showEditorModal.value) {
    e.preventDefault()
    saveFile()
    return
  }

  // Escape — Close shortcuts guide, editor modal, or blur search input
  if (e.key === 'Escape') {
    e.preventDefault()
    if (showShortcutsHelp.value) {
      showShortcutsHelp.value = false
    } else if (showEditorModal.value) {
      closeEditorConfirm()
    } else if (document.activeElement === searchInput.value) {
      searchInput.value?.blur()
    } else if (searchQuery.value) {
      searchQuery.value = ''
      isSearching.value = false
      loadFiles()
    } else {
      selectedItems.value = []
      allSelected.value = false
    }
    return
  }

  // F1 or '?' — Show Keyboard Shortcuts Help Modal
  if (e.key === 'F1' || (e.key === '?' && e.shiftKey)) {
    e.preventDefault()
    showShortcutsHelp.value = !showShortcutsHelp.value
    return
  }

  // Global Ctrl + F: Focus Search Input (if editor is NOT open)
  if (e.ctrlKey && e.key === 'f' && !showEditorModal.value) {
    e.preventDefault()
    searchInput.value?.focus()
    return
  }

  const tag = e.target.tagName.toLowerCase()
  if (tag === 'input' || tag === 'textarea' || tag === 'select') return

  // Ctrl+A — Select all
  if (e.ctrlKey && e.key === 'a') {
    e.preventDefault()
    toggleSelectAll()
  }

  // Ctrl+C — Copy selected items to clipboard
  if (e.ctrlKey && e.key === 'c' && hasSelected.value) {
    e.preventDefault()
    clipboard.value = {
      items: [...selectedItems.value],
      action: 'copy',
      sourcePath: currentPath.value || ''
    }
    showAlert('success', `${selectedItems.value.length} item(s) copied to clipboard`)
  }

  // Ctrl+X — Cut selected items to clipboard
  if (e.ctrlKey && e.key === 'x' && hasSelected.value) {
    e.preventDefault()
    clipboard.value = {
      items: [...selectedItems.value],
      action: 'move',
      sourcePath: currentPath.value || ''
    }
    showAlert('success', `${selectedItems.value.length} item(s) cut to clipboard`)
  }

  // Ctrl+V — Paste from clipboard
  if (e.ctrlKey && e.key === 'v' && clipboard.value.items.length > 0) {
    e.preventDefault()
    pasteFromClipboard()
  }

  // Delete — Delete selected items
  if (e.key === 'Delete' && hasSelected.value) {
    e.preventDefault()
    bulkDelete()
  }

  // F2 — Rename (single selection only)
  if (e.key === 'F2' && selectedItems.value.length === 1) {
    e.preventDefault()
    const item = items.value.find(i => i.name === selectedItems.value[0].name)
    if (item) {
      renameName.value = item.name
      renameItem.value = item
      showRenameModal.value = true
    }
  }

  // F5 — Refresh
  if (e.key === 'F5') {
    e.preventDefault()
    loadFiles(true)
  }

  // Backspace — Go up one level
  if (e.key === 'Backspace' && currentPath.value) {
    e.preventDefault()
    goUpOneLevel()
  }

  // Selected escape is handled at start of handleKeyboardShortcuts
}

const pasteFromClipboard = async () => {
  if (!clipboard.value.items.length) return
  try {
    for (const it of clipboard.value.items) {
      await axios.post(`/file-manager/${props.domain}/${clipboard.value.action}`, {
        sourcePath: clipboard.value.sourcePath,
        name: it.name,
        destinationPath: currentPath.value || ''
      })
    }
    showAlert('success', `${clipboard.value.items.length} item(s) ${clipboard.value.action === 'copy' ? 'copied' : 'moved'} successfully`)
    // Clear clipboard after move (cut), keep after copy
    if (clipboard.value.action === 'move') {
      clipboard.value = { items: [], action: '', sourcePath: '' }
    }
    selectedItems.value = []
    loadFiles(true)
  } catch (err) {
    showAlert('danger', `Paste failed: ${err.response?.data?.error || 'Unknown error'}`)
  }
}

// Git Token Management
const checkGitToken = async () => {
  try {
    const response = await axios.get(`/file-manager/${props.domain}/git/token`)
    gitTokenExists.value = response.data.hasToken
  } catch (error) {
    gitTokenExists.value = false
  }
}

const saveGitToken = async () => {
  if (!gitTokenInput.value.trim()) return
  try {
    gitTokenSaving.value = true
    await axios.post(`/file-manager/${props.domain}/git/token`, {
      token: gitTokenInput.value.trim()
    })
    showAlert('success', 'Git token saved successfully.')
    gitTokenInput.value = ''
    gitTokenExists.value = true
    showGitTokenForm.value = false
  } catch (error) {
    showAlert('danger', error.response?.data?.error || 'Failed to save git token')
  } finally {
    gitTokenSaving.value = false
  }
}

const showAlert = (type, message) => {
  alert.value = { show: true, type, message }
  setTimeout(() => alert.value.show = false, 5000)
}

const openContextMenu = (event, item) => {
  contextMenu.value = {
    show: true,
    x: event.clientX,
    y: event.clientY,
    item: item
  }
}

const closeContextMenu = () => {
  contextMenu.value.show = false
}

const openPermissionsModal = (item) => {
  selectedItem.value = item
  newPermissions.value = item.permissions
  recursivePermissions.value = false
  showPermissionsModal.value = true
}

const changePermissions = async () => {
  try {
    await axios.post(`/file-manager/${props.domain}/chmod`, {
      path: currentPath.value || '',
      name: selectedItem.value.name,
      permissions: newPermissions.value,
      recursive: recursivePermissions.value
    })
    showAlert('success', 'Permissions updated')
    showPermissionsModal.value = false
    loadFiles(true)
  } catch (error) {
    showAlert('danger', error.response?.data?.error || 'Failed to update permissions')
  }
}

const loadFiles = async (forceRefresh = false) => {
  try {
    loading.value = true
    isSearching.value = false
    searchResults.value = []
    const response = await axios.post(`/file-manager/${props.domain}/list`, {
      path: currentPath.value || '',
      showHidden: showHidden.value,
      refresh: forceRefresh
    })
    items.value = response.data.items
    breadcrumbs.value = response.data.breadcrumbs
    selectedItems.value = []
    allSelected.value = false
  } catch (error) {
    showAlert('danger', 'Failed to load files')
  } finally {
    loading.value = false
    // Load git status in background without blocking file list rendering!
    loadGitStatus()
  }
}

const handleSearch = async () => {
  if (!searchQuery.value || searchQuery.value.length < 2) {
    if (isSearching.value) loadFiles()
    return
  }

  if (!deepSearch.value) {
    isSearching.value = false
    return
  }

  try {
    loading.value = true
    isSearching.value = true
    const response = await axios.post(`/file-manager/${props.domain}/search`, {
      query: searchQuery.value,
      path: currentPath.value || '',
      type: searchType.value
    })
    searchResults.value = response.data.results
    currentPage.value = 1
  } catch (error) {
    showAlert('danger', 'Search failed')
  } finally {
    loading.value = false
  }
}

const loadGitStatus = async () => {
  try {
    gitLoading.value = true
    const response = await axios.post(`/file-manager/${props.domain}/git/status`, {
      path: currentPath.value || ''
    })
    gitInfo.value = {
      available: response.data.available ?? false,
      message: response.data.message || '',
      repoRoot: response.data.repoRoot || '',
      branch: response.data.branch || '',
      branches: response.data.branches || [],
      remoteBranches: response.data.remoteBranches || [],
      allBranches: response.data.allBranches || [],
      lastCommit: response.data.lastCommit || null,
      hasToken: response.data.hasToken ?? false,
      statusLines: response.data.statusLines || [],
      stashes: response.data.stashes || [],
      dirty: response.data.dirty || false
    }

    if (response.data.hasToken !== undefined) {
      gitTokenExists.value = response.data.hasToken
    }

    if (gitInfo.value.branch && !gitSelectedBranch.value) {
      gitSelectedBranch.value = gitInfo.value.branch
    }
  } catch (error) {
    gitInfo.value.available = false
  } finally {
    gitLoading.value = false
  }
}

const performGitAction = async (action, payload = {}) => {
  try {
    gitActionLoading.value = true
    const response = await axios.post(`/file-manager/${props.domain}/git/action`, {
      path: currentPath.value || '',
      action,
      ...payload
    })

    gitLastOutput.value = response.data.output || response.data.message
    showAlert('success', response.data.message || 'Action completed')

    if (action === 'commit') gitCommitMessage.value = ''
    if (action === 'switch_branch' && payload.branch) gitSelectedBranch.value = payload.branch
    
    await loadFiles(true)
  } catch (error) {
    gitLastOutput.value = error.response?.data?.error || 'Action failed'
    showAlert('danger', gitLastOutput.value)
  } finally {
    gitActionLoading.value = false
  }
}

const runGitCommit = () => performGitAction('commit', { message: gitCommitMessage.value.trim() })
const runGitSwitchBranch = () => performGitAction('switch_branch', { branch: gitSelectedBranch.value })
const runGitFetch = () => performGitAction('fetch')
const runGitPull = () => performGitAction('pull')
const runGitPush = () => performGitAction('push')
const runGitCreateBranch = async () => {
  if (!newBranchInput.value.trim()) return
  await performGitAction('create_branch', { branch: newBranchInput.value.trim() })
  newBranchInput.value = ''
  showNewBranchModal.value = false
}

const navigateTo = (path) => {
  currentPath.value = path
  currentPage.value = 1
  loadFiles()
  const newUrl = path 
    ? `${window.location.pathname}?path=${encodeURIComponent(path)}` 
    : window.location.pathname
  window.history.pushState({ path }, '', newUrl)
}

const openDirectory = (name) => {
  const path = currentPath.value ? `${currentPath.value}/${name}` : name
  currentPath.value = path
  currentPage.value = 1
  loadFiles()
  const newUrl = `${window.location.pathname}?path=${encodeURIComponent(path)}`
  window.history.pushState({ path }, '', newUrl)
}

const goUpOneLevel = () => {
  if (!currentPath.value) return
  const pathParts = currentPath.value.split('/').filter(Boolean)
  pathParts.pop()
  const path = pathParts.join('/')
  currentPath.value = path
  currentPage.value = 1
  loadFiles()
  const newUrl = path 
    ? `${window.location.pathname}?path=${encodeURIComponent(path)}` 
    : window.location.pathname
  window.history.pushState({ path }, '', newUrl)
}

const switchScope = (targetScope) => {
  if (targetScope === 'projects') {
    router.visit('/file-manager/projects')
  } else if (targetScope === 'root') {
    router.visit('/file-manager/root')
  }
}

const onDomainSelect = (selectedDomain) => {
  if (selectedDomain) {
    router.visit(`/file-manager/${selectedDomain}`)
  }
}

const goBack = () => {
  if (props.scope === 'domain') {
    router.visit('/domains')
  } else {
    router.visit('/dashboard')
  }
}

const createFile = async () => {
  try {
    await axios.post(`/file-manager/${props.domain}/create-file`, {
      path: currentPath.value || '',
      name: newFileName.value
    })
    showAlert('success', 'File created')
    showCreateFileModal.value = false
    newFileName.value = ''
    loadFiles(true)
  } catch (error) {
    showAlert('danger', error.response?.data?.error || 'Failed to create file')
  }
}

const createDirectory = async () => {
  try {
    await axios.post(`/file-manager/${props.domain}/create-directory`, {
      path: currentPath.value || '',
      name: newDirName.value
    })
    showAlert('success', 'Folder created')
    showCreateDirModal.value = false
    newDirName.value = ''
    loadFiles(true)
  } catch (error) {
    showAlert('danger', error.response?.data?.error || 'Failed to create folder')
  }
}

const openRenameModal = (item) => {
  selectedItem.value = item
  renameName.value = item.name
  showRenameModal.value = true
}

const renameItem = async () => {
  try {
    await axios.post(`/file-manager/${props.domain}/rename`, {
      path: currentPath.value || '',
      oldName: selectedItem.value.name,
      newName: renameName.value
    })
    showAlert('success', 'Renamed successfully')
    showRenameModal.value = false
    loadFiles(true)
  } catch (error) {
    showAlert('danger', error.response?.data?.error || 'Failed to rename')
  }
}

const confirmDelete = (item) => {
  isBulkDelete.value = false
  selectedItem.value = item
  permanentDelete.value = false
  showDeleteModal.value = true
}

const executeDelete = async () => {
  try {
    deleteProcessing.value = true
    if (isBulkDelete.value) {
      const res = await axios.post(`/file-manager/${props.domain}/delete-multiple`, {
        path: currentPath.value || '',
        items: selectedItems.value.map(i => i.name),
        permanent: permanentDelete.value
      })
      showAlert('success', res.data.message || (permanentDelete.value ? 'Items deleted permanently' : 'Items moved to Recycle Bin'))
      selectedItems.value = []
      allSelected.value = false
    } else {
      const res = await axios.post(`/file-manager/${props.domain}/delete`, {
        path: currentPath.value || '',
        name: selectedItem.value.name,
        permanent: permanentDelete.value
      })
      showAlert('success', res.data.message || (permanentDelete.value ? 'Item deleted permanently' : 'Item moved to Recycle Bin'))
    }
    showDeleteModal.value = false
    loadFiles(true)
    fetchTrashCount()
  } catch (error) {
    showAlert('danger', error.response?.data?.error || 'Failed to delete')
  } finally {
    deleteProcessing.value = false
  }
}

const filteredTrashItems = computed(() => {
  if (!trashSearch.value) return trashItems.value
  const q = trashSearch.value.toLowerCase()
  return trashItems.value.filter(i =>
    i.original_name.toLowerCase().includes(q) ||
    i.original_path.toLowerCase().includes(q)
  )
})

const isAllTrashSelected = computed(() => {
  return filteredTrashItems.value.length > 0 &&
         selectedTrashIds.value.length === filteredTrashItems.value.length
})

const openTrashModal = () => {
  showTrashModal.value = true
  loadTrash()
}

const fetchTrashCount = async () => {
  try {
    const res = await axios.post(`/file-manager/${props.domain}/trash/list`)
    trashTotalCount.value = res.data.count || 0
    trashTotalSize.value = res.data.total_size || '0 B'
  } catch (e) {}
}

const loadTrash = async () => {
  try {
    loadingTrash.value = true
    selectedTrashIds.value = []
    const res = await axios.post(`/file-manager/${props.domain}/trash/list`)
    trashItems.value = res.data.items || []
    trashTotalCount.value = res.data.count || 0
    trashTotalSize.value = res.data.total_size || '0 B'
  } catch (err) {
    showAlert('danger', 'Failed to load Recycle Bin')
  } finally {
    loadingTrash.value = false
  }
}

const toggleSelectAllTrash = () => {
  if (isAllTrashSelected.value) {
    selectedTrashIds.value = []
  } else {
    selectedTrashIds.value = filteredTrashItems.value.map(i => i.id)
  }
}

const restoreTrashItem = async (item) => {
  try {
    trashActionLoading.value = true
    await axios.post(`/file-manager/${props.domain}/trash/restore`, {
      ids: [item.id]
    })
    showAlert('success', `Restored "${item.original_name}"`)
    await loadTrash()
    loadFiles(true)
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to restore item')
  } finally {
    trashActionLoading.value = false
  }
}

const restoreSelectedTrash = async () => {
  if (!selectedTrashIds.value.length) return
  try {
    trashActionLoading.value = true
    const res = await axios.post(`/file-manager/${props.domain}/trash/restore`, {
      ids: selectedTrashIds.value
    })
    showAlert('success', res.data.message || 'Items restored')
    selectedTrashIds.value = []
    await loadTrash()
    loadFiles(true)
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to restore items')
  } finally {
    trashActionLoading.value = false
  }
}

const deleteTrashPermanentlyItem = async (item) => {
  if (!confirm(`Permanently delete "${item.original_name}"? This cannot be undone.`)) return
  try {
    trashActionLoading.value = true
    await axios.post(`/file-manager/${props.domain}/trash/delete-permanently`, {
      ids: [item.id]
    })
    showAlert('success', 'Item permanently deleted')
    await loadTrash()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to delete item')
  } finally {
    trashActionLoading.value = false
  }
}

const deleteSelectedTrashPermanently = async () => {
  if (!selectedTrashIds.value.length) return
  if (!confirm(`Permanently delete ${selectedTrashIds.value.length} selected items from Recycle Bin? This cannot be undone.`)) return
  try {
    trashActionLoading.value = true
    await axios.post(`/file-manager/${props.domain}/trash/delete-permanently`, {
      ids: selectedTrashIds.value
    })
    showAlert('success', 'Items permanently deleted')
    selectedTrashIds.value = []
    await loadTrash()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to delete items')
  } finally {
    trashActionLoading.value = false
  }
}

const confirmEmptyTrash = async () => {
  if (!confirm('Are you sure you want to empty the Recycle Bin? All deleted items will be permanently erased.')) return
  try {
    trashActionLoading.value = true
    await axios.post(`/file-manager/${props.domain}/trash/empty`)
    showAlert('success', 'Recycle Bin emptied')
    await loadTrash()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to empty Recycle Bin')
  } finally {
    trashActionLoading.value = false
  }
}

const editFile = async (name) => {
  try {
    const filePath = currentPath.value ? `${currentPath.value}/${name}` : name
    const response = await axios.post(`/file-manager/${props.domain}/read`, { path: filePath })
    fileContent.value = response.data.content
    originalFileContent.value = response.data.content
    editingFile.value = name
    fileIsTruncated.value = Boolean(response.data.is_truncated)
    fileTruncatedMessage.value = response.data.truncated_message || ''
    fileIsReadOnly.value = Boolean(response.data.read_only)
    showEditorModal.value = true
    
    // Auto-detect language
    const lowerName = name.toLowerCase()
    const ext = lowerName.split('.').pop()
    const modes = {
      'php': 'php', 'blade.php': 'php', 'js': 'javascript', 'jsx': 'javascript',
      'ts': 'typescript', 'tsx': 'typescript', 'vue': 'html', 'html': 'html',
      'css': 'css', 'scss': 'scss', 'sass': 'sass', 'less': 'less',
      'json': 'json', 'sh': 'sh', 'bash': 'sh', 'zsh': 'sh',
      'sql': 'sql', 'py': 'python', 'md': 'markdown', 'xml': 'xml',
      'svg': 'xml', 'yaml': 'yaml', 'yml': 'yaml', 'ini': 'ini',
      'conf': 'apache_conf', 'htaccess': 'apache_conf', 'dockerfile': 'dockerfile'
    }
    if (lowerName.includes('env') || lowerName.endsWith('.env') || lowerName.includes('.env.')) {
      detectedMode.value = 'sh'
    } else {
      detectedMode.value = modes[ext] || modes[lowerName] || 'text'
    }

    nextTick(() => {
      initAceEditor()
      setTimeout(() => {
        if (aceEditor) aceEditor.resize()
      }, 150)
    })
  } catch (error) {
    const msg = error.response?.data?.error || 'Failed to read file'
    showAlert('danger', msg)
  }
}

const initAceEditor = () => {
  if (aceEditor) aceEditor.destroy()
  
  aceEditor = ace.edit("ace-editor-container")
  aceEditor.setTheme("ace/theme/monokai")
  aceEditor.session.setMode(`ace/mode/${detectedMode.value}`)
  aceEditor.setValue(fileContent.value, -1)
  
  // Options
  aceEditor.setOptions({
    fontSize: "14px",
    enableBasicAutocompletion: !fileIsReadOnly.value,
    enableLiveAutocompletion: !fileIsReadOnly.value,
    showPrintMargin: false,
    scrollPastEnd: 0.5,
    wrap: true,
    readOnly: fileIsReadOnly.value
  })

  // Close editor on pressing Esc inside the Ace Editor
  aceEditor.commands.addCommand({
    name: 'closeEditorOnEsc',
    bindKey: {win: 'Esc', mac: 'Esc'},
    exec: function(editor) {
      closeEditorConfirm()
    }
  })

  // Save editor content on pressing Ctrl + S / Cmd + S inside the Ace Editor
  aceEditor.commands.addCommand({
    name: 'saveFileOnCtrlS',
    bindKey: {win: 'Ctrl-S', mac: 'Command-S'},
    exec: function(editor) {
      if (!fileIsReadOnly.value) {
        saveFile()
      }
    }
  })

  aceEditor.on('change', () => {
    fileContent.value = aceEditor.getValue()
  })
}

const saveFile = async () => {
  if (fileIsReadOnly.value) {
    showAlert('warning', 'Saving is disabled because this file is in read-only preview mode.')
    return
  }
  try {
    saving.value = true
    const filePath = currentPath.value ? `${currentPath.value}/${editingFile.value}` : editingFile.value
    await axios.post(`/file-manager/${props.domain}/save`, { path: filePath, content: fileContent.value })
    showAlert('success', 'File saved')
    originalFileContent.value = fileContent.value
    // We don't closeEditor here anymore, just keep editing
    loadFiles(true)
  } catch (error) {
    showAlert('danger', error.response?.data?.error || error.response?.data?.message || 'Failed to save file')
  } finally {
    saving.value = false
  }
}

const closeEditor = () => {
  if (aceEditor) {
    aceEditor.destroy()
    aceEditor = null
  }
  showEditorModal.value = false
  editingFile.value = ''
  fileContent.value = ''
  fileIsTruncated.value = false
  fileTruncatedMessage.value = ''
  fileIsReadOnly.value = false
  document.body.style.overflow = '' // Restore scroll
  document.body.classList.remove('editor-open')
}

const closeEditorConfirm = () => {
  const isDirty = fileContent.value !== originalFileContent.value
  if (isDirty) {
    showUnsavedConfirmModal.value = true
  } else {
    closeEditor()
  }
}

const formatContent = () => {
  if (detectedMode.value === 'json') {
    try {
      const obj = JSON.parse(fileContent.value)
      const formatted = JSON.stringify(obj, null, 2)
      aceEditor.setValue(formatted, -1)
      fileContent.value = formatted
    } catch (e) {
      showAlert('danger', 'Invalid JSON content')
    }
  }
}

const jumpToPath = (path) => {
  const parts = path.split('/')
  parts.pop() // Remove filename
  currentPath.value = parts.join('/')
  loadFiles()
}

watch(showEditorModal, (val) => {
  if (val) {
    document.body.style.overflow = 'hidden'
    document.body.classList.add('editor-open')
    nextTick(() => {
      setTimeout(() => {
        if (aceEditor) aceEditor.resize()
      }, 150)
    })
  } else {
    document.body.style.overflow = ''
    document.body.classList.remove('editor-open')
  }
})

const triggerUpload = () => fileInput.value.click()

const handleFileUpload = (e) => processFilesUpload(e.target.files)

const handleWindowDragEnter = (e) => {
  e.preventDefault()
  isDragging.value = true
  dragCounter.value++
}

const handleWindowDragLeave = (e) => {
  e.preventDefault()
  dragCounter.value--
  if (dragCounter.value === 0) {
    isDragging.value = false
  }
}

const handleWindowDragOver = (e) => {
  e.preventDefault()
  isDragging.value = true
}

const handleWindowDrop = (e) => {
  e.preventDefault()
  isDragging.value = false
  dragCounter.value = 0
  if (e.dataTransfer && e.dataTransfer.files) {
    processFilesUpload(e.dataTransfer.files)
  }
}

const cancelUpload = () => {
  if (uploadController.value) {
    uploadController.value.abort()
  }
  uploading.value = false
}

const processFilesUpload = async (files) => {
  if (!files.length) return
  uploading.value = true
  
  const CHUNK_SIZE = 10 * 1024 * 1024 // 10MB chunks
  let hasUploadError = false
  let successfulUploads = 0
  
  for (let i = 0; i < files.length; i++) {
    if (!uploading.value) break
    
    const file = files[i]
    uploadFileName.value = file.name
    uploadProgress.value = 0
    
    if (file.size <= CHUNK_SIZE) {
      // Single upload fallback for small files
      const formData = new FormData()
      formData.append('file', file)
      formData.append('path', currentPath.value || '')
      
      uploadController.value = new AbortController()
      
      try {
        await axios.post(`/file-manager/${props.domain}/upload`, formData, {
          signal: uploadController.value.signal,
          onUploadProgress: (p) => uploadProgress.value = Math.round((p.loaded * 100) / p.total)
        })
        successfulUploads++
      } catch (err) {
        hasUploadError = true
        if (axios.isCancel(err) || err.name === 'CanceledError') {
          showAlert('warning', 'Upload cancelled')
          break
        } else {
          showAlert('danger', `Upload failed: ${file.name}`)
          break
        }
      }
    } else {
      // Chunked upload for files larger than 10MB
      const totalChunks = Math.ceil(file.size / CHUNK_SIZE)
      let uploadError = false
      
      for (let chunkIndex = 0; chunkIndex < totalChunks; chunkIndex++) {
        if (!uploading.value) break
        
        const start = chunkIndex * CHUNK_SIZE
        const end = Math.min(start + CHUNK_SIZE, file.size)
        const chunkFile = file.slice(start, end)
        
        const formData = new FormData()
        formData.append('file', chunkFile, file.name)
        formData.append('path', currentPath.value || '')
        formData.append('isChunk', 'true')
        formData.append('chunkIndex', chunkIndex.toString())
        formData.append('totalChunks', totalChunks.toString())
        formData.append('originalName', file.name)
        
        uploadController.value = new AbortController()
        
        try {
          await axios.post(`/file-manager/${props.domain}/upload`, formData, {
            signal: uploadController.value.signal,
            onUploadProgress: (p) => {
              const chunkProgress = (p.loaded / p.total) * (end - start)
              const totalUploaded = start + chunkProgress
              uploadProgress.value = Math.round((totalUploaded * 100) / file.size)
            }
          })
        } catch (err) {
          uploadError = true
          hasUploadError = true
          if (axios.isCancel(err) || err.name === 'CanceledError') {
            showAlert('warning', 'Upload cancelled')
          } else {
            showAlert('danger', `Upload failed: ${file.name} (Chunk ${chunkIndex + 1}/${totalChunks})`)
          }
          break
        }
      }
      
      if (!uploadError && uploading.value) {
        successfulUploads++
      }
      
      if (uploadError || !uploading.value) {
        break
      }
    }
  }
  uploading.value = false
  uploadController.value = null
  if (fileInput.value) fileInput.value.value = ''
  if (!hasUploadError && successfulUploads > 0) {
    showAlert('success', `${successfulUploads} file${successfulUploads > 1 ? 's' : ''} uploaded successfully`)
  }
  loadFiles(true)
}

const downloadFile = (name) => {
  const filePath = currentPath.value ? `${currentPath.value}/${name}` : name
  window.location.href = `/file-manager/${props.domain}/download?path=${encodeURIComponent(filePath)}`
}

const isSelected = (item) => selectedItems.value.some(si => si.name === item.name)
const toggleSelectItem = (item, event = null) => {
  const isShiftPressed = event && event.shiftKey
  
  if (isShiftPressed && lastSelected.value && paginatedItems.value.length > 0) {
    const list = paginatedItems.value
    const prevIdx = list.findIndex(i => i.name === lastSelected.value.name)
    const currIdx = list.findIndex(i => i.name === item.name)
    
    if (prevIdx > -1 && currIdx > -1) {
      const start = Math.min(prevIdx, currIdx)
      const end = Math.max(prevIdx, currIdx)
      
      const itemsToToggle = list.slice(start, end + 1)
      const shouldSelect = !selectedItems.value.some(si => si.name === item.name)
      
      itemsToToggle.forEach(it => {
        const idx = selectedItems.value.findIndex(si => si.name === it.name)
        if (shouldSelect) {
          if (idx === -1) selectedItems.value.push({ name: it.name, type: it.type })
        } else {
          if (idx > -1) selectedItems.value.splice(idx, 1)
        }
      })
      lastSelected.value = item
      return
    }
  }
  
  const idx = selectedItems.value.findIndex(si => si.name === item.name)
  if (idx > -1) {
    selectedItems.value.splice(idx, 1)
    lastSelected.value = selectedItems.value.length ? selectedItems.value[selectedItems.value.length - 1] : null
  } else {
    selectedItems.value.push({ name: item.name, type: item.type })
    lastSelected.value = item
  }

  // Update allSelected state automatically
  if (items.value.length > 0 && selectedItems.value.length === items.value.length) {
    allSelected.value = true
  } else {
    allSelected.value = false
  }
}

const toggleSelectAll = () => {
  if (allSelected.value) {
    selectedItems.value = []
    allSelected.value = false
  } else {
    selectedItems.value = items.value.map(i => ({ name: i.name, type: i.type }))
    allSelected.value = true
  }
}

const bulkDelete = () => { isBulkDelete.value = true; permanentDelete.value = false; showDeleteModal.value = true }

const bulkZip = async () => {
  const name = prompt('Zip name:', 'archive.zip')
  if (!name) return
  try {
    await axios.post(`/file-manager/${props.domain}/zip`, {
      path: currentPath.value || '',
      items: selectedItems.value.map(i => i.name),
      zipName: name.endsWith('.zip') ? name : name + '.zip'
    })
    showAlert('success', 'Zip created')
    selectedItems.value = []
    loadFiles(true)
  } catch (err) { showAlert('danger', err.response?.data?.error || 'Zip failed') }
}

const bulkCopyMove = (action) => {
  copyMoveAction.value = action
  copyMoveItem.value = { name: `${selectedItems.value.length} items` }
  isBulkCopyMove.value = true
  bulkCopyMoveItems.value = [...selectedItems.value]
  copyMoveDestination.value = currentPath.value || ''
  showCopyMoveModal.value = true
}

const openCopyMoveModal = (item, action) => {
  copyMoveAction.value = action
  copyMoveItem.value = item
  isBulkCopyMove.value = false
  copyMoveDestination.value = currentPath.value || ''
  showCopyMoveModal.value = true
}

const closeCopyMoveModal = () => showCopyMoveModal.value = false

const executeCopyMove = async () => {
  copyMoveProcessing.value = true
  try {
    const itemsToProcess = isBulkCopyMove.value ? bulkCopyMoveItems.value : [copyMoveItem.value]
    for (const it of itemsToProcess) {
      await axios.post(`/file-manager/${props.domain}/${copyMoveAction.value}`, {
        sourcePath: currentPath.value || '',
        name: it.name,
        destinationPath: copyMoveDestination.value || ''
      })
    }
    showAlert('success', 'Action completed')
    closeCopyMoveModal()
    loadFiles(true)
  } catch (err) { showAlert('danger', 'Action failed') }
  finally { copyMoveProcessing.value = false }
}

const itemIsArchive = (item) => {
  if (!item) return false
  const name = item.name.toLowerCase()
  return name.endsWith('.zip') || name.endsWith('.tar.gz') || name.endsWith('.tar')
}
const openExtractModal = (item) => {
  extractItem.value = item
  showExtractModal.value = true
}

const executeExtract = async () => {
  extractProcessing.value = true
  try {
    await axios.post(`/file-manager/${props.domain}/extract`, {
      path: currentPath.value || '',
      name: extractItem.value.name,
      destination: extractDestination.value
    })
    showAlert('success', 'Extracted')
    showExtractModal.value = false
    loadFiles(true)
  } catch (err) { showAlert('danger', 'Extraction failed') }
  finally { extractProcessing.value = false }
}

const handleDoubleClick = (item) => {
  if (item.type === 'directory') openDirectory(item.name)
  else if (item.editable) editFile(item.name)
}

const scrollToGit = () => document.getElementById('git-panel')?.scrollIntoView({ behavior: 'smooth' })

</script>

<style scoped>
.glass-card {
  background: rgba(255, 255, 255, 0.85);
  backdrop-filter: blur(8px) saturate(160%);
  border: 1px solid rgba(255, 255, 255, 0.4);
  border-radius: 1rem;
  box-shadow: 0 10px 40px -10px rgba(0, 0, 0, 0.1);
  will-change: transform, opacity;
}

.nav-pill-btn {
  display: flex;
  align-items: center;
  gap: 12px;
  width: 100%;
  padding: 10px 16px;
  border: none;
  background: transparent;
  border-radius: 12px;
  color: #67748e;
  font-size: 14px;
  transition: all 0.2s ease;
  margin-bottom: 4px;
  text-align: left;
}

.nav-pill-btn:hover { background: rgba(0, 0, 0, 0.04); color: #344767; }
.nav-pill-btn.active { background: #fff; color: #5e72e4; font-weight: 700; shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.1); }

.glass-search { background: rgba(0, 0, 0, 0.05); border-radius: 10px; width: 220px; }
.file-row-modern { 
  transition: background-color 0.2s ease, transform 0.2s ease; 
  border-bottom: 1px solid rgba(0,0,0,0.03); 
  will-change: background-color, transform;
  cursor: pointer;
  user-select: none;
}
.file-row-modern:hover { background: rgba(94, 114, 228, 0.05); transform: translateX(2px); }
.file-row-modern.selected { background: rgba(94, 114, 228, 0.08); }

.search-wrapper-premium {
  display: flex;
  align-items: center;
  background: #fff;
  border: 1px solid rgba(0, 0, 0, 0.08);
  border-radius: 12px;
  padding: 4px 12px;
  min-width: 350px;
  transition: all 0.3s ease;
}

.search-wrapper-premium:focus-within {
  border-color: #5e72e4;
  box-shadow: 0 0 0 3px rgba(94, 114, 228, 0.1);
}

.search-type-selector {
  display: flex;
  align-items: center;
  gap: 4px;
}

.search-type-selector select {
  padding: 4px 20px 4px 4px;
  width: auto;
  font-size: 11px;
  color: #344767;
}

.search-input-box {
  display: flex;
  align-items: center;
  flex-grow: 1;
  gap: 8px;
}

.search-input-box input {
  font-size: 13px;
  height: 32px;
}

.btn-icon-only.btn-rounded {
  border-radius: 50% !important;
  width: 38px;
  height: 38px;
  padding: 0;
  display: flex;
  align-items: center;
  justify-content: center;
}

.file-icon-box { width: 36px; height: 36px; border-radius: 10px; display: flex; align-items: center; justify-content: center; }
.bg-light-warning { background: rgba(251, 207, 51, 0.15); }
.bg-light-info { background: rgba(17, 205, 239, 0.15); }

.action-btn-circle {
  width: 30px; height: 30px; border-radius: 50%; border: none; background: transparent;
  color: #67748e; display: flex; align-items: center; justify-content: center; transition: all 0.2s;
}
.action-btn-circle:hover { 
  background: white; 
  color: #5e72e4; 
  box-shadow: 0 4px 10px rgba(0,0,0,0.08); 
  transform: translateY(-1px);
}

.bulk-actions-overlay { position: sticky; bottom: 10px; z-index: 100; border-radius: 12px; }

.git-console {
  background: #1e1e2f; color: #a9b7c6; padding: 1rem; border-radius: 12px;
  font-family: 'Fira Code', monospace; font-size: 12px; border: 1px solid rgba(255,255,255,0.1);
}

.context-menu {
  position: fixed; z-index: 3000; background: rgba(255, 255, 255, 0.98);
  backdrop-filter: none; border-radius: 12px; box-shadow: 0 15px 50px rgba(0, 0, 0, 0.2);
  min-width: 200px; padding: 8px; border: 1px solid rgba(0, 0, 0, 0.05);
}
.context-menu-item { padding: 8px 12px; border-radius: 8px; font-size: 13px; cursor: pointer; display: flex; align-items: center; }
.context-menu-item:hover { background: #5e72e4; color: white; }
.context-menu-divider { height: 1px; background: rgba(0,0,0,0.05); margin: 4px 0; }

.fullscreen-editor-overlay {
  position: fixed; top: 0; left: 0; right: 0; bottom: 0; z-index: 9999 !important;
  background: #1e1e1e; display: flex; flex-direction: column;
  width: 100vw; height: 100vh;
}

.editor-header {
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
  min-height: 60px;
}

.editor-toast-alert {
  position: absolute;
  top: 80px;
  right: 20px;
  z-index: 10000;
  display: flex;
  align-items: center;
  padding: 12px 24px;
  border-radius: 12px;
  animation: slideInRight 0.3s ease;
}

.editor-toast-alert.bg-success {
  background-color: #2dce89 !important;
}

.editor-toast-alert.bg-danger {
  background-color: #f5365c !important;
}

@keyframes slideInRight {
  from {
    transform: translateX(100%);
    opacity: 0;
  }
  to {
    transform: translateX(0);
    opacity: 1;
  }
}

.spin-animation { animation: rotate 2s linear infinite; }
@keyframes rotate { from { transform: rotate(0deg); } to { transform: rotate(360deg); } }

.fade-enter-active, .fade-leave-active { transition: opacity 0.3s; }
.fade-enter-from, .fade-leave-to { opacity: 0; }

.slide-up-enter-active, .slide-up-leave-active { transition: all 0.3s ease-out; }
.slide-up-enter-from { transform: translateY(20px); opacity: 0; }
.slide-up-leave-to { transform: translateY(20px); opacity: 0; }

.upload-drop-zone-overlay {
  position: fixed;
  top: 0;
  left: 0;
  width: 100vw;
  height: 100vh;
  z-index: 20000; /* Overlays the entire screen */
  background: rgba(94, 114, 228, 0.92);
  backdrop-filter: blur(12px);
  display: flex;
  align-items: center;
  justify-content: center;
  text-align: center;
  pointer-events: none; /* Allow drop events to pass through if needed, though we handle them on window */
}
.drop-zone-content {
  pointer-events: auto;
}
.drop-zone-icon-box {
  width: 120px;
  height: 120px;
  background: rgba(255, 255, 255, 0.2);
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  margin: 0 auto;
}

.form-check-input {
  cursor: pointer;
  border: 1.5px solid #d2d6da !important;
  border-radius: 4px !important;
  transition: all 0.2s ease;
  width: 18px !important;
  height: 18px !important;
  margin-top: 0 !important;
}

.form-check-input:checked {
  background-color: #5e72e4 !important;
  border-color: #5e72e4 !important;
}

.form-check-input:hover {
  border-color: #5e72e4 !important;
}

/* Responsive Media Queries for All Screen Sizes */
@media (max-width: 1199.98px) {
  .search-wrapper-premium {
    min-width: 250px;
  }
}

@media (max-width: 991.98px) {
  .search-wrapper-premium {
    min-width: 220px;
    width: 100%;
  }
  .toggle-switches-bar {
    width: 100%;
    justify-content: space-around;
  }
}

@media (max-width: 575.98px) {
  .search-wrapper-premium {
    min-width: 100%;
    width: 100%;
  }
  .toggle-switches-bar {
    width: 100%;
    justify-content: space-between;
    padding-left: 0.75rem !important;
    padding-right: 0.75rem !important;
  }
  .file-row-modern td {
    padding-top: 0.5rem;
    padding-bottom: 0.5rem;
  }
  .bulk-actions-overlay {
    flex-direction: column;
    align-items: stretch !important;
  }
  .bulk-actions-overlay .d-flex {
    justify-content: space-between;
    width: 100%;
  }
}
</style>
