<template>
  <MainLayout>
    <Head :title="`Database Workspace: ${database}`" />

    <div class="container-fluid py-3 min-vh-100 d-flex flex-column">

      <!-- Header & Breadcrumbs -->
      <div class="row mb-3 align-items-center">
        <div class="col-12 d-flex justify-content-between align-items-center flex-wrap gap-2">
          <div>
            <nav aria-label="breadcrumb">
              <ol class="breadcrumb bg-transparent mb-1 p-0">
                <li class="breadcrumb-item text-xs">
                  <a class="opacity-5 text-dark" href="/database">Databases</a>
                </li>
                <li class="breadcrumb-item text-xs text-dark active font-weight-bold" aria-current="page">
                  {{ database }}
                </li>
              </ol>
            </nav>
            <h4 class="font-weight-bolder mb-0 d-flex align-items-center gap-2">
              <i class="material-symbols-rounded" :class="engine === 'postgres' ? 'text-primary' : 'text-info'">{{ engine === 'postgres' ? 'deployed_code' : 'database' }}</i>
              {{ database }}
              <span class="badge" :class="engine === 'postgres' ? 'bg-gradient-primary' : 'bg-gradient-secondary'">{{ engine === 'postgres' ? 'PostgreSQL' : 'MySQL' }}</span>
              <span class="badge bg-gradient-info text-xxs font-weight-bold ms-1">{{ tables.length }} Tables</span>
            </h4>
          </div>

          <!-- Tab Bar Navigation -->
          <div class="d-flex align-items-center gap-2">
            <div class="btn-group btn-group-sm bg-white p-1 border-radius-lg border shadow-sm">
              <button class="btn btn-xs mb-0 border-radius-md" :class="activeTab === 'browse' ? 'btn-primary' : 'btn-outline-white text-dark'" @click="activeTab = 'browse'">
                <i class="material-symbols-rounded text-xs me-1">table_chart</i> Data & Schema
              </button>
              <button class="btn btn-xs mb-0 border-radius-md" :class="activeTab === 'designer' ? 'btn-primary' : 'btn-outline-white text-dark'" @click="activeTab = 'designer'; loadDesignerSchema()">
                <i class="material-symbols-rounded text-xs me-1">hub</i> ER Diagram
              </button>
              <button class="btn btn-xs mb-0 border-radius-md" :class="activeTab === 'sql' ? 'btn-primary' : 'btn-outline-white text-dark'" @click="activeTab = 'sql'">
                <i class="material-symbols-rounded text-xs me-1">terminal</i> SQL Console
              </button>
              <button class="btn btn-xs mb-0 border-radius-md" :class="activeTab === 'search_replace' ? 'btn-primary' : 'btn-outline-white text-dark'" @click="activeTab = 'search_replace'">
                <i class="material-symbols-rounded text-xs me-1">find_replace</i> Search & Replace
              </button>
              <button class="btn btn-xs mb-0 border-radius-md" :class="activeTab === 'processlist' ? 'btn-primary' : 'btn-outline-white text-dark'" @click="activeTab = 'processlist'; loadProcesslist()">
                <i class="material-symbols-rounded text-xs me-1">query_stats</i> Processlist
              </button>
              <button class="btn btn-xs mb-0 border-radius-md" :class="activeTab === 'create_table' ? 'btn-primary' : 'btn-outline-white text-dark'" @click="activeTab = 'create_table'">
                <i class="material-symbols-rounded text-xs me-1">add_box</i> New Table
              </button>
              <button class="btn btn-xs mb-0 border-radius-md" :class="activeTab === 'export_import' ? 'btn-primary' : 'btn-outline-white text-dark'" @click="activeTab = 'export_import'">
                <i class="material-symbols-rounded text-xs me-1">import_export</i> Export / Import
              </button>
            </div>

            <button class="btn btn-sm btn-outline-secondary mb-0 border-radius-lg" @click="loadTables" :disabled="loadingTables">
              <i class="material-symbols-rounded text-sm me-1" :class="{ 'spin-animation': loadingTables }">refresh</i> Refresh
            </button>
          </div>
        </div>
      </div>

      <!-- Alert Banner -->
      <transition name="fade">
        <div v-if="alert.show" :class="`alert alert-${alert.type} alert-dismissible fade show mb-3 border-radius-lg shadow-sm`">
          <span class="alert-icon"><i class="material-symbols-rounded">{{ alert.type === 'success' ? 'check_circle' : 'error' }}</i></span>
          <span class="alert-text ms-2 font-weight-bold text-white">{{ alert.message }}</span>
          <button type="button" class="btn-close" @click="alert.show = false"></button>
        </div>
      </transition>

      <!-- Main Workspace Card -->
      <div class="card flex-grow-1 shadow-xl border-radius-xl overflow-hidden d-flex flex-column" style="height: calc(100vh - 160px); min-height: 600px;">
        
        <!-- Tab 1: Browse Data & Schema -->
        <div v-if="activeTab === 'browse'" class="d-flex flex-grow-1 overflow-hidden h-100">
          
          <!-- Left Sidebar: Tables List -->
          <div class="db-tables-sidebar border-end p-3 d-flex flex-column bg-gray-50 h-100" style="width: 280px; min-width: 250px;">
            <div class="search-box mb-3">
              <div class="input-group input-group-sm bg-white border-radius-lg overflow-hidden border shadow-sm">
                <span class="input-group-text border-0 bg-transparent text-secondary"><i class="material-symbols-rounded text-sm">search</i></span>
                <input v-model="tableSearchQuery" type="text" class="form-control border-0 ps-1 text-xs" placeholder="Filter tables..." />
                <button v-if="tableSearchQuery" class="btn btn-link p-0 m-0 me-2 text-secondary" @click="tableSearchQuery = ''">
                  <i class="material-symbols-rounded text-xs">close</i>
                </button>
              </div>
            </div>

            <div class="tables-list-scroll flex-grow-1 pe-1" style="overflow-y: auto !important; overscroll-behavior: contain;" @wheel.stop>
              <div v-if="loadingTables" class="text-center py-4 text-secondary">
                <div class="spinner-border spinner-border-sm text-primary" role="status"></div>
                <p class="text-xs mt-2 mb-0">Loading tables...</p>
              </div>

              <div v-else-if="filteredTables.length === 0" class="text-center py-4 text-muted">
                <i class="material-symbols-rounded text-secondary opacity-5 fs-2 mb-1">search_off</i>
                <p class="text-xs mb-0">No tables found</p>
              </div>

              <button v-else v-for="t in filteredTables" :key="t.name" 
                class="table-list-item w-100 text-start d-flex align-items-center justify-content-between p-2 border-radius-lg mb-1"
                :class="{ active: selectedTable === t.name }"
                @click="selectTable(t.name)">
                <div class="d-flex align-items-center text-truncate me-2">
                  <i class="material-symbols-rounded text-sm me-2" :class="selectedTable === t.name ? 'text-primary font-weight-bold' : 'text-secondary'">table_rows</i>
                  <span class="text-xs font-weight-bold text-truncate" :title="t.name">{{ t.name }}</span>
                </div>
                <span class="badge badge-sm bg-gray-200 text-dark text-xxs px-2 py-1 border-radius-sm">{{ t.rows }}</span>
              </button>
            </div>

            <div class="pt-3 border-top mt-auto d-flex flex-column gap-2">
              <button class="btn btn-xs btn-outline-primary w-100 mb-0" @click="activeTab = 'create_table'">
                <i class="material-symbols-rounded text-xs me-1">add</i> New Table
              </button>
              <div class="dropdown w-100">
                <button class="btn btn-xs btn-outline-danger w-100 mb-0 dropdown-toggle-custom d-flex align-items-center justify-content-center gap-1 shadow-none" type="button" data-bs-toggle="dropdown" :disabled="tables.length === 0">
                  <i class="material-symbols-rounded text-xs">delete_sweep</i> Danger Zone
                  <i class="material-symbols-rounded text-xxs ms-auto">expand_more</i>
                </button>
                <ul class="dropdown-menu shadow-xl border-0 p-2 position-absolute" style="z-index: 99999 !important; min-width: 190px;">
                  <li>
                    <a class="dropdown-item text-xs text-warning border-radius-md py-2 d-flex align-items-center" href="#" @click.prevent="openSafetyGuard('truncate_all', database)">
                      <i class="material-symbols-rounded text-sm me-2 text-warning">cleaning_services</i>
                      Truncate All Tables
                    </a>
                  </li>
                  <li>
                    <a class="dropdown-item text-xs text-danger border-radius-md py-2 d-flex align-items-center" href="#" @click.prevent="openSafetyGuard('drop_all', database)">
                      <i class="material-symbols-rounded text-sm me-2 text-danger">delete_forever</i>
                      Drop All Tables
                    </a>
                  </li>
                </ul>
              </div>
            </div>
          </div>

          <!-- Right Panel: Data Grid & Schema Inspector -->
          <div class="db-main-content flex-grow-1 p-3 bg-white d-flex flex-column h-100 overflow-hidden">
            <template v-if="selectedTable">
              <!-- Table Sub-Header & Controls -->
              <div class="d-flex justify-content-between align-items-center flex-wrap gap-2 mb-2 pb-2 border-bottom position-relative" style="z-index: 1050;">
                <div class="d-flex align-items-center gap-2">
                  <h5 class="mb-0 font-weight-bolder text-dark">{{ selectedTable }}</h5>
                  <span v-if="tableSchema" class="badge bg-light text-secondary border text-xxs">{{ tableSchema.columns.length }} cols</span>
                  
                  <!-- Sub-mode toggle: Data vs Schema vs Operations -->
                  <div class="btn-group btn-group-sm shadow-none ms-3">
                    <button class="btn btn-xs border-radius-lg" :class="subView === 'data' ? 'btn-primary' : 'btn-outline-secondary'" @click="subView = 'data'">
                      <i class="material-symbols-rounded text-xs me-1">dataset</i> Data Grid
                    </button>
                    <button class="btn btn-xs border-radius-lg ms-1" :class="subView === 'schema' ? 'btn-primary' : 'btn-outline-secondary'" @click="subView = 'schema'">
                      <i class="material-symbols-rounded text-xs me-1">schema</i> Structure
                    </button>
                    <button class="btn btn-xs border-radius-lg ms-1" :class="subView === 'operations' ? 'btn-primary' : 'btn-outline-secondary'" @click="subView = 'operations'">
                      <i class="material-symbols-rounded text-xs me-1">build</i> Operations
                    </button>
                  </div>
                </div>

                <div class="d-flex align-items-center gap-2">
                  <button v-if="subView === 'data'" class="btn btn-sm bg-gradient-success mb-0 border-radius-lg" @click="openInsertRowModal">
                    <i class="material-symbols-rounded text-sm me-1">add_circle</i> Insert Row
                  </button>
                  <button v-if="subView === 'schema'" class="btn btn-sm bg-gradient-primary mb-0 border-radius-lg" @click="openAddColumnModal">
                    <i class="material-symbols-rounded text-sm me-1">add</i> Add Column
                  </button>
                  <button v-if="subView === 'schema'" class="btn btn-sm btn-outline-secondary mb-0 border-radius-lg" @click="openAlterTableModal">
                    <i class="material-symbols-rounded text-sm me-1">settings</i> Table Settings
                  </button>
                  <button class="btn btn-sm btn-outline-secondary mb-0 border-radius-lg" @click="loadTableData" :disabled="loadingData">
                    <i class="material-symbols-rounded text-sm me-1" :class="{ 'spin-animation': loadingData }">refresh</i> Refresh
                  </button>
                  <div class="dropdown position-relative" style="z-index: 1051;">
                    <button class="btn btn-sm btn-dark mb-0 border-radius-lg dropdown-toggle-custom d-flex align-items-center gap-1 shadow-sm" type="button" data-bs-toggle="dropdown">
                      <i class="material-symbols-rounded text-sm">tune</i>
                      <span>Actions</span>
                      <i class="material-symbols-rounded text-xs ms-1">expand_more</i>
                    </button>
                    <ul class="dropdown-menu dropdown-menu-end shadow-xl border-0 p-1.5 position-absolute" style="z-index: 99999 !important; min-width: 180px; margin-top: 4px;">
                      <li>
                        <a class="dropdown-item text-xs border-radius-md py-2 d-flex align-items-center" href="#" @click.prevent="quickQuery(`SELECT * FROM \`${selectedTable}\` LIMIT 50`)">
                          <i class="material-symbols-rounded text-sm me-2 text-primary">terminal</i>
                          Query Table
                        </a>
                      </li>
                      <li>
                        <a class="dropdown-item text-xs border-radius-md py-2 d-flex align-items-center" href="#" @click.prevent="exportTableCsv(selectedTable)">
                          <i class="material-symbols-rounded text-sm me-2 text-info">download</i>
                          Export CSV
                        </a>
                      </li>
                      <li>
                        <a class="dropdown-item text-xs border-radius-md py-2 d-flex align-items-center" href="#" @click.prevent="exportTableSql(selectedTable)">
                          <i class="material-symbols-rounded text-sm me-2 text-info">code</i>
                          Export SQL
                        </a>
                      </li>
                      <li><hr class="dropdown-divider my-1"></li>
                      <li>
                        <a class="dropdown-item text-xs text-warning border-radius-md py-2 d-flex align-items-center" href="#" @click.prevent="openSafetyGuard('truncate', selectedTable)">
                          <i class="material-symbols-rounded text-sm me-2 text-warning">delete_sweep</i>
                          Truncate Table
                        </a>
                      </li>
                      <li>
                        <a class="dropdown-item text-xs text-danger border-radius-md py-2 d-flex align-items-center" href="#" @click.prevent="openSafetyGuard('drop', selectedTable)">
                          <i class="material-symbols-rounded text-sm me-2 text-danger">delete_forever</i>
                          Drop Table
                        </a>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>

              <!-- SubView 1: Data Grid (With Inline Editing & FK Quick Lookup Popovers) -->
              <div v-if="subView === 'data'" class="flex-grow-1 d-flex flex-column overflow-hidden">
                <!-- Filters & Search Toolbar -->
                <div class="d-flex justify-content-between align-items-center mb-3 flex-wrap gap-2 flex-shrink-0">
                  <div class="d-flex align-items-center gap-2">
                    <div class="search-input-box bg-gray-100 px-2 py-1 border-radius-lg border d-flex align-items-center" style="width: 260px;">
                      <i class="material-symbols-rounded text-sm me-1 text-secondary">search</i>
                      <input v-model="dataSearchQuery" type="text" class="form-control border-0 bg-transparent p-0 text-xs" placeholder="Search rows..." @keyup.enter="loadTableData" />
                      <button v-if="dataSearchQuery" class="btn btn-link p-0 m-0 text-secondary" @click="dataSearchQuery = ''; loadTableData()">
                        <i class="material-symbols-rounded text-xs">close</i>
                      </button>
                    </div>
                    <select v-model="dataSearchCol" class="form-select form-select-sm text-xs border-radius-lg" style="width: 140px;" @change="loadTableData">
                      <option value="">All Columns</option>
                      <option v-for="c in tableColumns" :key="c" :value="c">{{ c }}</option>
                    </select>
                  </div>

                  <div class="d-flex align-items-center gap-3">
                    <small class="text-xxs text-muted"><i class="material-symbols-rounded text-xs align-middle">info</i> Double-click any cell to edit inline</small>
                    <div v-if="selectedRows.length > 0" class="d-flex align-items-center gap-2">
                      <span class="text-xs font-weight-bold text-primary">{{ selectedRows.length }} selected</span>
                      <button class="btn btn-xs btn-danger mb-0 border-radius-lg" @click="bulkDeleteRows">Delete Selected</button>
                    </div>

                    <div class="d-flex align-items-center gap-2">
                      <span class="text-xxs text-secondary text-uppercase font-weight-bold">Rows:</span>
                      <select v-model="perPage" class="form-select form-select-sm text-xs border-radius-lg" style="width: 80px;" @change="currentPage = 1; loadTableData()">
                        <option :value="10">10</option>
                        <option :value="25">25</option>
                        <option :value="50">50</option>
                        <option :value="100">100</option>
                      </select>
                    </div>
                  </div>
                </div>

                <!-- Internal Table Scroll Container -->
                <div class="table-responsive flex-grow-1 border border-radius-lg position-relative internal-table-scroll" 
                  style="height: 480px; max-height: 480px; overflow-y: auto !important; overscroll-behavior: contain; z-index: 1;"
                  @wheel.stop>
                  <div v-if="loadingData" class="text-center py-5">
                    <div class="spinner-border text-primary" role="status"></div>
                    <p class="text-xs text-secondary mt-2">Loading table rows...</p>
                  </div>

                  <div v-else-if="tableRows.length === 0" class="text-center py-5 text-muted">
                    <i class="material-symbols-rounded text-secondary opacity-5 fs-1 mb-2">inbox</i>
                    <h6 class="text-dark font-weight-bold">No Records Found</h6>
                    <p class="text-xs text-secondary mb-3">This table is empty or no rows match your search query.</p>
                    <button class="btn btn-sm bg-gradient-primary border-radius-lg" @click="openInsertRowModal">Insert First Row</button>
                  </div>

                  <table v-else class="table table-hover align-items-center mb-0">
                    <thead class="bg-gray-100 sticky-top" style="z-index: 2;">
                      <tr>
                        <th style="width: 40px;" class="ps-3">
                          <input type="checkbox" class="form-check-input" :checked="allRowsSelected" @click.prevent="toggleSelectAllRows" />
                        </th>
                        <th v-for="col in tableColumns" :key="col" 
                          class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8 cursor-pointer user-select-none"
                          @click="sortBy(col)">
                          <div class="d-flex align-items-center justify-content-between">
                            <span>{{ col }} <span v-if="primaryKeys.includes(col)" class="badge bg-primary text-white text-xxs ms-1">PK</span></span>
                            <i class="material-symbols-rounded text-xs ms-1" v-if="sortCol === col">
                              {{ sortDir === 'ASC' ? 'arrow_upward' : 'arrow_downward' }}
                            </i>
                          </div>
                        </th>
                        <th class="text-center text-uppercase text-secondary text-xxs font-weight-bolder opacity-8" style="width: 90px;">Actions</th>
                      </tr>
                    </thead>
                    <tbody>
                      <tr v-for="(row, idx) in tableRows" :key="idx" class="data-row-hover" :class="{ 'bg-light-primary': isRowSelected(row) }">
                        <td class="ps-3">
                          <input type="checkbox" class="form-check-input" :checked="isRowSelected(row)" @click.prevent.stop="toggleSelectRow(row)" />
                        </td>
                        <td v-for="col in tableColumns" :key="col" 
                          class="text-xs text-dark font-weight-bold text-truncate cursor-pointer user-select-none position-relative" 
                          style="max-width: 250px;" 
                          :title="row[col]"
                          @dblclick.stop="startInlineEdit(idx, col, row[col])">
                          
                          <!-- Inline Editing Box -->
                          <div v-if="inlineEditCell.rowIndex === idx && inlineEditCell.colName === col" class="d-flex align-items-center gap-1">
                            <input ref="inlineInputRef" v-model="inlineEditCell.value" type="text" 
                              class="form-control form-control-sm text-xs py-0 px-1 border-primary" 
                              @keyup.enter="saveInlineEdit(row, col)" 
                              @keyup.esc="cancelInlineEdit" 
                              @blur="saveInlineEdit(row, col)" />
                          </div>

                          <!-- Normal Display -->
                          <template v-else>
                            <span v-if="row[col] === null" class="badge bg-light text-secondary font-monospace text-xxs opacity-7">NULL</span>
                            <span v-else>
                              {{ row[col] }}
                              <i v-if="getFkConstraint(selectedTable, col)" class="material-symbols-rounded text-info text-xxs ms-1 cursor-pointer" 
                                title="Click for Foreign Key lookup preview"
                                @click.stop="openFkLookup(getFkConstraint(selectedTable, col).REFERENCED_TABLE_NAME, getFkConstraint(selectedTable, col).REFERENCED_COLUMN_NAME, row[col], $event)">
                                link
                              </i>
                            </span>
                          </template>
                        </td>
                        <td class="text-center">
                          <div class="d-flex justify-content-center gap-1">
                            <button class="action-btn-sm" @click.stop="openEditRowModal(row)" title="Edit Row">
                              <i class="material-symbols-rounded text-sm text-info">edit</i>
                            </button>
                            <button class="action-btn-sm" @click.stop="deleteSingleRow(row)" title="Delete Row">
                              <i class="material-symbols-rounded text-sm text-danger">delete</i>
                            </button>
                          </div>
                        </td>
                      </tr>
                    </tbody>
                  </table>
                </div>

                <!-- Pagination Bar -->
                <div v-if="totalPages > 1" class="d-flex justify-content-between align-items-center pt-3 border-top mt-auto flex-shrink-0">
                  <span class="text-xs text-secondary font-weight-bold">
                    Showing {{ (currentPage - 1) * perPage + 1 }} to {{ Math.min(currentPage * perPage, totalRows) }} of {{ totalRows }} rows
                  </span>
                  <ul class="pagination pagination-primary pagination-xs mb-0">
                    <li class="page-item" :class="{ disabled: currentPage === 1 }">
                      <button class="page-link" @click="currentPage--; loadTableData()"><i class="material-symbols-rounded">chevron_left</i></button>
                    </li>
                    <li class="page-item disabled"><span class="page-link">Page {{ currentPage }} of {{ totalPages }}</span></li>
                    <li class="page-item" :class="{ disabled: currentPage === totalPages }">
                      <button class="page-link" @click="currentPage++; loadTableData()"><i class="material-symbols-rounded">chevron_right</i></button>
                    </li>
                  </ul>
                </div>
              </div>

              <!-- SubView 2: Schema / Structure (Columns, Indexes & Foreign Key Builder) -->
              <div v-else-if="subView === 'schema'" class="flex-grow-1 overflow-y-auto pe-2" style="max-height: 520px;" @wheel.stop>
                <div v-if="loadingSchema" class="text-center py-5">
                  <div class="spinner-border text-primary" role="status"></div>
                  <p class="text-xs text-secondary mt-2">Loading schema details...</p>
                </div>

                <template v-else-if="tableSchema">
                  <!-- Columns Table -->
                  <div class="d-flex justify-content-between align-items-center mb-3">
                    <h6 class="font-weight-bolder text-dark mb-0">Columns Definition</h6>
                    <div class="d-flex gap-2">
                      <button class="btn btn-xs btn-outline-primary border-radius-lg mb-0" @click="openAddColumnModal">
                        <i class="material-symbols-rounded text-xs me-1">add</i> Add Column
                      </button>
                      <button class="btn btn-xs btn-outline-secondary border-radius-lg mb-0" @click="openAlterTableModal">
                        <i class="material-symbols-rounded text-xs me-1">settings</i> Table Settings
                      </button>
                    </div>
                  </div>

                  <div class="table-responsive border border-radius-lg mb-4">
                    <table class="table align-items-center mb-0">
                      <thead class="bg-gray-100">
                        <tr>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8 ps-3">Field</th>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Type</th>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Null</th>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Key</th>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Default</th>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Extra</th>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Comment</th>
                          <th class="text-center text-uppercase text-secondary text-xxs font-weight-bolder opacity-8" style="width: 90px;">Actions</th>
                        </tr>
                      </thead>
                      <tbody>
                        <tr v-for="c in tableSchema.columns" :key="c.name">
                          <td class="ps-3 font-weight-bold text-xs text-dark">
                            {{ c.name }}
                            <span v-if="c.is_primary" class="badge bg-gradient-primary text-white text-xxs ms-1">PRIMARY</span>
                          </td>
                          <td><code class="text-xs text-primary font-weight-bold">{{ c.type }}</code></td>
                          <td><span :class="c.null ? 'badge bg-light text-dark' : 'badge bg-secondary'">{{ c.null ? 'YES' : 'NO' }}</span></td>
                          <td><span v-if="c.key" class="badge bg-info text-white text-xxs">{{ c.key }}</span><span v-else class="text-secondary">-</span></td>
                          <td class="text-xs text-dark">{{ c.default !== null ? c.default : 'NULL' }}</td>
                          <td class="text-xs text-secondary">{{ c.extra || '-' }}</td>
                          <td class="text-xs text-muted">{{ c.comment || '-' }}</td>
                          <td class="text-center">
                            <div class="d-flex justify-content-center gap-1">
                              <button class="action-btn-sm" @click="openEditColumnModal(c)" title="Edit Column / Type">
                                <i class="material-symbols-rounded text-sm text-info">edit</i>
                              </button>
                              <button class="action-btn-sm" @click="saveDropColumn(c.name)" title="Drop Column">
                                <i class="material-symbols-rounded text-sm text-danger">delete</i>
                              </button>
                            </div>
                          </td>
                        </tr>
                      </tbody>
                    </table>
                  </div>

                  <!-- Indexes Section -->
                  <div class="d-flex justify-content-between align-items-center mb-3">
                    <h6 class="font-weight-bolder text-dark mb-0">Indexes</h6>
                    <button class="btn btn-xs btn-outline-primary border-radius-lg mb-0" @click="openAddIndexModal">
                      <i class="material-symbols-rounded text-xs me-1">add</i> Add Index
                    </button>
                  </div>
                  <div class="table-responsive border border-radius-lg mb-4">
                    <table class="table align-items-center mb-0">
                      <thead class="bg-gray-100">
                        <tr>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8 ps-3">Index Name</th>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Type</th>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Columns</th>
                          <th class="text-center text-uppercase text-secondary text-xxs font-weight-bolder opacity-8" style="width: 70px;">Action</th>
                        </tr>
                      </thead>
                      <tbody>
                        <tr v-for="idx in tableSchema.indexes" :key="idx.name">
                          <td class="ps-3 font-weight-bold text-xs text-dark">{{ idx.name }}</td>
                          <td>
                            <span :class="idx.unique ? 'badge bg-success' : 'badge bg-secondary'">
                              {{ idx.name === 'PRIMARY' ? 'PRIMARY KEY' : (idx.unique ? 'UNIQUE' : 'INDEX') }}
                            </span>
                          </td>
                          <td class="text-xs text-dark font-weight-bold">{{ idx.columns.join(', ') }}</td>
                          <td class="text-center">
                            <button v-if="idx.name !== 'PRIMARY'" class="action-btn-sm" @click="saveDropIndex(idx.name)" title="Drop Index">
                              <i class="material-symbols-rounded text-sm text-danger">delete</i>
                            </button>
                          </td>
                        </tr>
                      </tbody>
                    </table>
                  </div>

                  <!-- Foreign Keys Section -->
                  <div class="d-flex justify-content-between align-items-center mb-3">
                    <h6 class="font-weight-bolder text-dark mb-0">Foreign Keys</h6>
                    <button class="btn btn-xs btn-outline-primary border-radius-lg mb-0" @click="openAddFkModal">
                      <i class="material-symbols-rounded text-xs me-1">add</i> Add Foreign Key
                    </button>
                  </div>
                  <div v-if="tableSchema.foreign_keys.length > 0" class="table-responsive border border-radius-lg">
                    <table class="table align-items-center mb-0">
                      <thead class="bg-gray-100">
                        <tr>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8 ps-3">Constraint</th>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Column</th>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Referenced Table</th>
                          <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Referenced Column</th>
                          <th class="text-center text-uppercase text-secondary text-xxs font-weight-bolder opacity-8" style="width: 70px;">Action</th>
                        </tr>
                      </thead>
                      <tbody>
                        <tr v-for="fk in tableSchema.foreign_keys" :key="fk.CONSTRAINT_NAME">
                          <td class="ps-3 font-weight-bold text-xs text-dark">{{ fk.CONSTRAINT_NAME }}</td>
                          <td class="text-xs text-primary font-weight-bold">{{ fk.COLUMN_NAME }}</td>
                          <td class="text-xs text-dark font-weight-bold">{{ fk.REFERENCED_TABLE_NAME }}</td>
                          <td class="text-xs text-info font-weight-bold">{{ fk.REFERENCED_COLUMN_NAME }}</td>
                          <td class="text-center">
                            <button class="action-btn-sm" @click="saveDropForeignKey(fk.CONSTRAINT_NAME)" title="Drop Foreign Key">
                              <i class="material-symbols-rounded text-sm text-danger">delete</i>
                            </button>
                          </td>
                        </tr>
                      </tbody>
                    </table>
                  </div>
                  <div v-else class="text-muted text-xs p-3 bg-gray-50 border-radius-lg border border-dashed text-center">
                    No foreign key constraints defined for this table.
                  </div>
                </template>
              </div>

              <!-- SubView 3: Table Operations (phpMyAdmin style) -->
              <div v-else-if="subView === 'operations'" class="flex-grow-1 overflow-y-auto pe-2" style="max-height: 520px;" @wheel.stop>
                <!-- Operation Result Alert -->
                <div v-if="operationResult" class="alert alert-info alert-dismissible fade show p-3 text-white border-radius-lg mb-3 shadow-sm">
                  <div class="d-flex align-items-center justify-content-between mb-2">
                    <span class="font-weight-bold text-xs">
                      <i class="material-symbols-rounded text-sm align-middle me-1">check_circle</i>
                      Operation {{ operationResult.operation }} on `{{ operationResult.table }}`
                    </span>
                    <button type="button" class="btn-close p-2" @click="operationResult = null"></button>
                  </div>
                  <div v-if="operationResult.results && operationResult.results.length" class="table-responsive bg-white border-radius-md p-1">
                    <table class="table table-sm table-borderless text-dark text-xxs mb-0">
                      <thead>
                        <tr class="border-bottom">
                          <th v-for="(v, k) in operationResult.results[0]" :key="k" class="font-weight-bold">{{ k }}</th>
                        </tr>
                      </thead>
                      <tbody>
                        <tr v-for="(r, idx) in operationResult.results" :key="idx">
                          <td v-for="(v, k) in r" :key="k">{{ v }}</td>
                        </tr>
                      </tbody>
                    </table>
                  </div>
                </div>

                <div class="row g-3">
                  <!-- Storage Footprint -->
                  <div class="col-12" v-if="currentTableObject">
                    <div class="card bg-gray-50 border shadow-none p-3 border-radius-xl">
                      <h6 class="font-weight-bolder text-xs text-uppercase text-secondary mb-3">Storage Footprint & Diagnostics</h6>
                      <div class="row g-2 text-center">
                        <div class="col-md-3 col-6">
                          <div class="p-2 bg-white border-radius-lg border">
                            <span class="text-xxs text-secondary text-uppercase d-block">Data Size</span>
                            <span class="text-sm font-weight-bold text-dark">{{ currentTableObject.data_size || currentTableObject.total_size }}</span>
                          </div>
                        </div>
                        <div class="col-md-3 col-6">
                          <div class="p-2 bg-white border-radius-lg border">
                            <span class="text-xxs text-secondary text-uppercase d-block">Index Size</span>
                            <span class="text-sm font-weight-bold text-dark">{{ currentTableObject.index_size || '0 B' }}</span>
                          </div>
                        </div>
                        <div class="col-md-3 col-6">
                          <div class="p-2 bg-white border-radius-lg border">
                            <span class="text-xxs text-secondary text-uppercase d-block">Overhead (Free)</span>
                            <span class="text-sm font-weight-bold" :class="currentTableObject.data_free > 0 ? 'text-warning' : 'text-success'">
                              {{ currentTableObject.overhead || '0 B' }}
                            </span>
                          </div>
                        </div>
                        <div class="col-md-3 col-6">
                          <div class="p-2 bg-white border-radius-lg border">
                            <span class="text-xxs text-secondary text-uppercase d-block">Engine / Collation</span>
                            <span class="text-xs font-weight-bold text-info">{{ currentTableObject.engine }} ({{ currentTableObject.collation }})</span>
                          </div>
                        </div>
                      </div>
                    </div>
                  </div>

                  <!-- Quick Maintenance Operations -->
                  <div class="col-md-6">
                    <div class="card border shadow-sm p-3 border-radius-xl h-100">
                      <h6 class="font-weight-bolder text-dark mb-1">
                        <i class="material-symbols-rounded text-info text-sm align-middle me-1">build_circle</i>
                        Table Maintenance
                      </h6>
                      <p class="text-xxs text-secondary mb-3">Execute administrative database commands directly on `{{ selectedTable }}`.</p>
                      
                      <div class="d-grid gap-2">
                        <button class="btn btn-sm btn-outline-primary text-start d-flex justify-content-between align-items-center mb-0" 
                          @click="runTableOperation('optimize')" :disabled="operatingTable">
                          <span><i class="material-symbols-rounded text-xs me-1 align-middle">speed</i> Optimize Table</span>
                          <span class="text-xxs text-secondary">Defragments space & indexes</span>
                        </button>
                        <button class="btn btn-sm btn-outline-secondary text-start d-flex justify-content-between align-items-center mb-0" 
                          @click="runTableOperation('check')" :disabled="operatingTable">
                          <span><i class="material-symbols-rounded text-xs me-1 align-middle">verified</i> Check Table</span>
                          <span class="text-xxs text-secondary">Scans for corrupted records</span>
                        </button>
                        <button class="btn btn-sm btn-outline-secondary text-start d-flex justify-content-between align-items-center mb-0" 
                          @click="runTableOperation('analyze')" :disabled="operatingTable">
                          <span><i class="material-symbols-rounded text-xs me-1 align-middle">insights</i> Analyze Table</span>
                          <span class="text-xxs text-secondary">Updates optimizer key statistics</span>
                        </button>
                        <button class="btn btn-sm btn-outline-warning text-start d-flex justify-content-between align-items-center mb-0" 
                          @click="runTableOperation('repair')" :disabled="operatingTable">
                          <span><i class="material-symbols-rounded text-xs me-1 align-middle">healing</i> Repair Table</span>
                          <span class="text-xxs text-secondary">Repairs damaged table files</span>
                        </button>
                      </div>
                    </div>
                  </div>

                  <!-- Table Duplication & Auto Increment -->
                  <div class="col-md-6">
                    <div class="card border shadow-sm p-3 border-radius-xl mb-3">
                      <h6 class="font-weight-bolder text-dark mb-1">
                        <i class="material-symbols-rounded text-success text-sm align-middle me-1">content_copy</i>
                        Duplicate / Copy Table
                      </h6>
                      <p class="text-xxs text-secondary mb-2">Clone `{{ selectedTable }}` with structure or data.</p>
                      
                      <div class="mb-2">
                        <label class="form-label text-xxs font-weight-bold text-uppercase mb-1">New Table Name</label>
                        <input v-model="copyTableForm.new_name" type="text" class="form-control form-control-sm text-xs" :placeholder="`${selectedTable}_copy`" />
                      </div>
                      <div class="d-flex align-items-center gap-3 mb-3">
                        <div class="form-check">
                          <input class="form-check-input" type="radio" value="structure_and_data" id="copyModeBoth" v-model="copyTableForm.mode">
                          <label class="form-check-label text-xs" for="copyModeBoth">Structure & Data</label>
                        </div>
                        <div class="form-check">
                          <input class="form-check-input" type="radio" value="structure" id="copyModeStruct" v-model="copyTableForm.mode">
                          <label class="form-check-label text-xs" for="copyModeStruct">Structure Only</label>
                        </div>
                      </div>
                      <button class="btn btn-xs bg-gradient-success mb-0" @click="copyTableAction" :disabled="copyingTable || !copyTableForm.new_name.trim()">
                        <span v-if="copyingTable" class="spinner-border spinner-border-sm me-1"></span>
                        <i class="material-symbols-rounded text-xs me-1 align-middle">content_copy</i> Copy Table
                      </button>
                    </div>

                    <!-- Auto Increment -->
                    <div class="card border shadow-sm p-3 border-radius-xl">
                      <h6 class="font-weight-bolder text-dark mb-1">
                        <i class="material-symbols-rounded text-primary text-sm align-middle me-1">tag</i>
                        AUTO_INCREMENT Seed
                      </h6>
                      <div class="d-flex align-items-center gap-2 mt-2">
                        <input v-model.number="autoIncForm.value" type="number" min="1" class="form-control form-control-sm text-xs" style="width: 140px;" />
                        <button class="btn btn-xs bg-gradient-primary mb-0" @click="saveAutoIncrement" :disabled="savingAutoInc">
                          <span v-if="savingAutoInc" class="spinner-border spinner-border-sm me-1"></span>
                          Save AUTO_INCREMENT
                        </button>
                      </div>
                    </div>
                  </div>
                </div>
              </div>
            </template>

            <!-- No Table Selected Prompt -->
            <div v-else class="text-center py-7 my-auto">
              <div class="icon-box-lg bg-light-primary mx-auto mb-3 shadow-sm border-radius-xl d-flex align-items-center justify-content-center" style="width: 64px; height: 64px; margin: 0 auto;">
                <i class="material-symbols-rounded text-primary" style="font-size: 32px;">table_chart</i>
              </div>
              <h5 class="text-dark font-weight-bolder">Select a Table</h5>
              <p class="text-secondary text-xs mb-4">Choose a table from the left sidebar to inspect rows or table schema</p>
            </div>
          </div>
        </div>

        <!-- Tab 2: ER Diagram / Database Designer (Layout Persistence & Export) -->
        <div v-else-if="activeTab === 'designer'" class="flex-grow-1 p-3 bg-gray-100 overflow-hidden d-flex flex-column h-100 position-relative">
          <!-- Toolbar -->
          <div class="d-flex justify-content-between align-items-center mb-2 px-2 flex-shrink-0">
            <div class="d-flex align-items-center gap-2">
              <h6 class="font-weight-bolder text-dark mb-0 d-flex align-items-center gap-1">
                <i class="material-symbols-rounded text-primary">hub</i>
                ER Diagram Topology
              </h6>
              <span v-if="designerTables.length > 0" class="badge bg-white text-dark border text-xxs ms-1">
                {{ designerTables.length }} tables, {{ designerRelationships.length }} relations
              </span>
            </div>

            <div class="d-flex align-items-center gap-2">
              <div class="btn-group btn-group-sm bg-white border border-radius-lg p-1 shadow-sm">
                <button class="btn btn-xs btn-link text-dark mb-0 px-2" @click="designerZoom = Math.min(2, designerZoom + 0.15)" title="Zoom In">
                  <i class="material-symbols-rounded text-xs">zoom_in</i>
                </button>
                <span class="text-xxs px-2 font-weight-bold text-secondary my-auto">{{ Math.round(designerZoom * 100) }}%</span>
                <button class="btn btn-xs btn-link text-dark mb-0 px-2" @click="designerZoom = Math.max(0.4, designerZoom - 0.15)" title="Zoom Out">
                  <i class="material-symbols-rounded text-xs">zoom_out</i>
                </button>
                <button class="btn btn-xs btn-link text-dark mb-0 px-2" @click="resetDesignerLayout" title="Reset Layout">
                  <i class="material-symbols-rounded text-xs">center_focus_strong</i>
                </button>
              </div>

              <button class="btn btn-xs btn-outline-info mb-0 border-radius-lg" @click="exportErDiagramSvg" title="Export diagram as SVG image">
                <i class="material-symbols-rounded text-xs me-1">download</i> Export SVG
              </button>
              <button class="btn btn-xs bg-gradient-primary mb-0 border-radius-lg" @click="autoArrangeDesigner">
                <i class="material-symbols-rounded text-xs me-1">auto_awesome</i> Auto Layout
              </button>
              <button class="btn btn-xs btn-outline-secondary mb-0 border-radius-lg" @click="loadDesignerSchema" :disabled="loadingDesigner">
                <i class="material-symbols-rounded text-xs me-1" :class="{ 'spin-animation': loadingDesigner }">refresh</i> Refresh
              </button>
            </div>
          </div>

          <!-- Interactive Designer Canvas Area -->
          <div class="designer-canvas-wrapper flex-grow-1 border border-radius-xl bg-white position-relative shadow-inner"
            style="overflow: auto !important; height: 550px; min-height: 500px; overscroll-behavior: contain;"
            @mousemove="handleCanvasMouseMove" @mouseup="handleCanvasMouseUp" @wheel.stop>
            
            <div v-if="loadingDesigner" class="text-center py-7">
              <div class="spinner-border text-primary" role="status"></div>
              <p class="text-xs text-secondary mt-2">Generating database schema topology graph...</p>
            </div>

            <div v-else-if="designerTables.length === 0" class="text-center py-7 text-muted">
              <i class="material-symbols-rounded text-secondary opacity-5 fs-1 mb-2">hub</i>
              <h6 class="text-dark font-weight-bold">No Tables Found</h6>
              <p class="text-xs text-secondary mb-0">Create tables to view database relationship topology.</p>
            </div>

            <div v-else ref="designerCanvasRef" class="designer-viewport position-relative"
              :style="{ width: designerCanvasWidth + 'px', height: designerCanvasHeight + 'px', transform: `scale(${designerZoom})`, transformOrigin: 'top left', transition: isDraggingTable ? 'none' : 'transform 0.2s ease' }">
              
              <!-- SVG Connector Layer -->
              <svg class="designer-svg-layer position-absolute top-0 start-0" :style="{ width: designerCanvasWidth + 'px', height: designerCanvasHeight + 'px', pointerEvents: 'none', zIndex: 1 }">
                <defs>
                  <marker id="arrow" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
                    <path d="M 0 0 L 10 5 L 0 10 z" fill="#5e72e4" />
                  </marker>
                </defs>

                <g v-for="(rel, idx) in designerRelationships" :key="idx">
                  <path :d="getRelationshipPath(rel)" 
                    stroke="#5e72e4" stroke-width="2" fill="none" 
                    stroke-dasharray="4" marker-end="url(#arrow)"
                    class="designer-rel-line" />
                </g>
              </svg>

              <!-- Draggable Table Cards -->
              <div v-for="t in designerTables" :key="t.name"
                class="designer-table-card card shadow-lg border-radius-lg border position-absolute bg-white"
                :style="{ left: (tablePositions[t.name]?.x || 50) + 'px', top: (tablePositions[t.name]?.y || 50) + 'px', width: '230px', zIndex: draggingTableName === t.name ? 100 : 10 }"
                @mousedown="startDraggingTable(t.name, $event)">
                
                <!-- Table Header -->
                <div class="card-header p-2 bg-gradient-dark text-white border-radius-top-lg d-flex align-items-center justify-content-between cursor-grab">
                  <div class="d-flex align-items-center text-truncate me-1">
                    <i class="material-symbols-rounded text-xs text-info me-1">table_rows</i>
                    <span class="text-xs font-weight-bold text-truncate">{{ t.name }}</span>
                  </div>
                  <span class="badge bg-white text-dark text-xxs">{{ t.columns.length }}</span>
                </div>

                <!-- Table Columns List -->
                <div class="card-body p-0 overflow-y-auto" style="max-height: 220px;" @wheel.stop>
                  <div v-for="col in t.columns" :key="col.name" 
                    class="designer-col-item px-2 py-1 border-bottom text-xxs d-flex align-items-center justify-content-between"
                    :class="{ 'bg-light-primary font-weight-bold': col.is_primary }">
                    <div class="d-flex align-items-center text-truncate me-1">
                      <i v-if="col.is_primary" class="material-symbols-rounded text-warning text-xxs me-1" title="Primary Key">key</i>
                      <i v-else-if="isColumnForeignKey(t.name, col.name)" class="material-symbols-rounded text-info text-xxs me-1" title="Foreign Key">link</i>
                      <span class="text-dark font-weight-bold text-truncate">{{ col.name }}</span>
                    </div>
                    <code class="text-secondary font-monospace opacity-8" style="font-size: 10px;">{{ col.type }}</code>
                  </div>
                </div>
              </div>

            </div>
          </div>
        </div>

        <!-- Tab 3: Interactive SQL Console (Query History Drawer) -->
        <div v-else-if="activeTab === 'sql'" class="flex-grow-1 p-4 bg-white overflow-y-auto d-flex flex-column h-100" @wheel.stop>
          <div class="d-flex justify-content-between align-items-center mb-3">
            <div>
              <h5 class="font-weight-bolder text-dark mb-0">SQL Query Console</h5>
              <small class="text-secondary">
                Execute raw SQL queries against <code>{{ database }}</code>
                <span class="text-xs text-muted ms-2">• Executes query at cursor or selection (Ctrl+Enter)</span>
              </small>
            </div>
            <div class="d-flex gap-2">
              <button class="btn btn-xs btn-outline-secondary mb-0" @click="showSqlHistoryDrawer = !showSqlHistoryDrawer">
                <i class="material-symbols-rounded text-xs me-1">history</i> Query History ({{ sqlHistory.length }})
              </button>
              <button class="btn btn-xs btn-outline-secondary mb-0" @click="sqlQuery = `SELECT * FROM \`${selectedTable || 'tables'}\` LIMIT 25`">SELECT Template</button>
              <button class="btn btn-xs btn-outline-secondary mb-0" @click="sqlQuery = `SHOW TABLES`">SHOW TABLES</button>
              <button class="btn btn-outline-info mb-0 border-radius-lg px-3" @click="explainQuery" :disabled="explainingSql || !sqlQuery.trim()">
                <span v-if="explainingSql" class="spinner-border spinner-border-sm me-1"></span>
                <i v-else class="material-symbols-rounded text-sm me-1">visibility</i>
                Explain Plan
              </button>
              <button class="btn bg-gradient-primary mb-0 border-radius-lg px-4" @click="runQuery" :disabled="executingSql || !sqlQuery.trim()">
                <span v-if="executingSql" class="spinner-border spinner-border-sm me-1"></span>
                <i v-else class="material-symbols-rounded text-sm me-1">play_arrow</i>
                Run Query (Ctrl+Enter)
              </button>
            </div>
          </div>

          <div class="row g-3 flex-grow-1 overflow-hidden">
            <!-- SQL Editor Box -->
            <div :class="showSqlHistoryDrawer ? 'col-md-8' : 'col-12'" class="d-flex flex-column h-100">
              <div class="sql-editor-container mb-3 shadow-inner border border-radius-lg bg-gradient-dark p-3">
                <textarea ref="sqlTextarea" v-model="sqlQuery" class="form-control bg-transparent border-0 text-white font-monospace text-sm" 
                  rows="6" placeholder="SELECT * FROM users WHERE active = 1;" @keydown.ctrl.enter.prevent="runQuery" @keydown.meta.enter.prevent="runQuery"></textarea>
              </div>

              <!-- EXPLAIN Execution Plan Result -->
              <div v-if="explainResult" class="sql-explain-container border border-radius-lg p-3 bg-gray-50 overflow-y-auto mb-3" @wheel.stop>
                <div class="d-flex justify-content-between align-items-center mb-2 pb-2 border-bottom">
                  <div class="d-flex align-items-center gap-2">
                    <span class="badge bg-info">EXPLAIN Query Plan</span>
                    <span class="text-xs text-secondary font-monospace text-truncate" style="max-width: 450px;">{{ explainResult.query }}</span>
                  </div>
                  <button class="btn btn-link text-secondary p-0 m-0 text-xs" @click="explainResult = null">Close</button>
                </div>
                <div class="table-responsive border border-radius-lg bg-white overflow-y-auto" style="max-height: 250px;">
                  <table class="table table-sm table-hover align-items-center mb-0">
                    <thead class="bg-gray-100">
                      <tr>
                        <th v-for="c in explainResult.columns" :key="c" class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8 ps-2">{{ c }}</th>
                      </tr>
                    </thead>
                    <tbody>
                      <tr v-for="(r, ri) in explainResult.rows" :key="ri">
                        <td v-for="c in explainResult.columns" :key="c" class="text-xs text-dark ps-2">
                          <span v-if="c === 'type' && r[c] === 'ALL'" class="badge bg-danger text-xxs">ALL (Full Scan)</span>
                          <span v-else-if="c === 'type' && r[c] === 'index'" class="badge bg-warning text-dark text-xxs">index</span>
                          <span v-else-if="c === 'type' && ['ref', 'range'].includes(r[c])" class="badge bg-info text-xxs">{{ r[c] }}</span>
                          <span v-else-if="c === 'type' && ['const', 'eq_ref'].includes(r[c])" class="badge bg-success text-xxs">{{ r[c] }}</span>
                          <span v-else>{{ r[c] === null ? 'NULL' : r[c] }}</span>
                        </td>
                      </tr>
                    </tbody>
                  </table>
                </div>
              </div>

              <!-- Query Results Section -->
              <div v-if="sqlResult" class="sql-results-container flex-grow-1 border border-radius-lg p-3 bg-gray-50 overflow-y-auto" @wheel.stop>
                <div class="d-flex justify-content-between align-items-center mb-3 pb-2 border-bottom">
                  <div class="d-flex align-items-center gap-2">
                    <span :class="sqlResult.success ? 'badge bg-success' : 'badge bg-danger'">
                      {{ sqlResult.success ? 'Success' : 'Query Failed' }}
                    </span>
                    <span v-if="sqlResult.execution_time_ms !== undefined" class="text-xs font-weight-bold text-secondary">
                      <i class="material-symbols-rounded text-xs align-middle">timer</i> {{ sqlResult.execution_time_ms }} ms
                    </span>
                    <span v-if="sqlResult.executed_sql" class="badge bg-white text-dark border font-monospace text-xs text-truncate d-inline-block shadow-none" style="max-width: 400px;" :title="sqlResult.executed_sql">
                      <i class="material-symbols-rounded text-xs align-middle me-1 text-primary">terminal</i>{{ sqlResult.executed_sql }}
                    </span>
                  </div>
                  <div class="d-flex align-items-center gap-2 flex-wrap">
                    <span v-if="sqlResult.type === 'select'" class="text-xs font-weight-bold text-dark">{{ sqlResult.count }} rows returned</span>
                    <span v-else-if="sqlResult.type === 'affected'" class="text-xs font-weight-bold text-dark">{{ sqlResult.affected_rows }} rows affected</span>
                    <template v-if="sqlResult.type === 'select' && sqlResult.rows && sqlResult.rows.length > 0">
                      <button
                        type="button"
                        class="btn btn-xs btn-outline-success mb-0 d-inline-flex align-items-center gap-1"
                        @click="exportSqlResultCsv"
                        title="Export SELECT query results to CSV"
                      >
                        <i class="material-symbols-rounded text-xs">download</i>
                        <span>Export CSV</span>
                      </button>
                      <button
                        type="button"
                        class="btn btn-xs btn-outline-danger mb-0 d-inline-flex align-items-center gap-1"
                        @click="exportSqlResultPdf"
                        :disabled="exportingSqlPdf"
                        title="Export SELECT query results to PDF"
                      >
                        <span v-if="exportingSqlPdf" class="spinner-border spinner-border-sm" style="width: 11px; height: 11px;"></span>
                        <i v-else class="material-symbols-rounded text-xs">picture_as_pdf</i>
                        <span>{{ exportingSqlPdf ? 'Exporting...' : 'Export PDF' }}</span>
                      </button>
                    </template>
                  </div>
                </div>

                <!-- SELECT Grid Result -->
                <div v-if="sqlResult.type === 'select' && sqlResult.rows" class="table-responsive border border-radius-lg bg-white overflow-y-auto" style="max-height: 350px;" @wheel.stop>
                  <table class="table table-hover align-items-center mb-0">
                    <thead class="bg-gray-100 sticky-top">
                      <tr>
                        <th v-for="c in sqlResult.columns" :key="c" class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8 ps-3">{{ c }}</th>
                      </tr>
                    </thead>
                    <tbody>
                      <tr v-for="(r, ri) in sqlResult.rows" :key="ri">
                        <td v-for="c in sqlResult.columns" :key="c" class="text-xs text-dark font-weight-bold ps-3">
                          <span v-if="r[c] === null" class="badge bg-light text-secondary font-monospace text-xxs opacity-7">NULL</span>
                          <span v-else>{{ r[c] }}</span>
                        </td>
                      </tr>
                    </tbody>
                  </table>
                </div>

                <!-- Non-SELECT Result Message -->
                <div v-else-if="sqlResult.message" class="alert alert-info py-2 px-3 text-xs text-white border-radius-lg mb-0">
                  <i class="material-symbols-rounded text-sm me-1 align-middle">info</i> {{ sqlResult.message }}
                </div>

                <!-- Error Message -->
                <div v-else-if="sqlResult.error" class="alert alert-danger py-2 px-3 text-xs text-white border-radius-lg mb-0 font-monospace">
                  <i class="material-symbols-rounded text-sm me-1 align-middle">error</i> {{ sqlResult.error }}
                </div>
              </div>
            </div>

            <!-- SQL Query History Drawer Side-Panel -->
            <div v-if="showSqlHistoryDrawer" class="col-md-4 d-flex flex-column h-100 border-start ps-3">
              <div class="d-flex justify-content-between align-items-center mb-2">
                <h6 class="font-weight-bolder text-dark mb-0 text-xs text-uppercase">Query History Log</h6>
                <button class="btn btn-link text-danger p-0 m-0 text-xxs" @click="clearSqlHistory">Clear History</button>
              </div>
              
              <div class="history-list flex-grow-1 overflow-y-auto pe-1" style="max-height: 480px;" @wheel.stop>
                <div v-if="sqlHistory.length === 0" class="text-center py-5 text-muted text-xs">
                  No past queries executed yet.
                </div>
                <div v-else v-for="(h, hi) in sqlHistory" :key="hi" 
                  class="history-item p-2 mb-2 border border-radius-lg bg-gray-50 cursor-pointer"
                  @click="sqlQuery = h.sql">
                  <div class="d-flex justify-content-between align-items-center mb-1">
                    <span :class="h.success ? 'badge bg-success text-xxs' : 'badge bg-danger text-xxs'">{{ h.success ? 'OK' : 'ERR' }}</span>
                    <span class="text-xxs text-secondary">{{ h.time }}</span>
                  </div>
                  <code class="text-xxs text-dark font-monospace text-truncate d-block" :title="h.sql">{{ h.sql }}</code>
                </div>
              </div>
            </div>
          </div>
        </div>

        <!-- Tab 4: Create Table Form -->
        <div v-else-if="activeTab === 'create_table'" class="flex-grow-1 p-4 bg-white overflow-y-auto h-100" @wheel.stop>
          <h5 class="font-weight-bolder text-dark mb-1">Create New Table</h5>
          <p class="text-xs text-secondary mb-4">Define table name, columns, and properties for <code>{{ database }}</code></p>

          <div class="row mb-4">
            <div class="col-md-4">
              <label class="form-label text-xs font-weight-bold text-uppercase">Table Name</label>
              <input v-model="newTable.name" type="text" class="form-control" placeholder="my_new_table" />
            </div>
            <div class="col-md-4">
              <label class="form-label text-xs font-weight-bold text-uppercase">Engine</label>
              <select v-model="newTable.engine" class="form-select">
                <option value="InnoDB">InnoDB (Standard)</option>
                <option value="MyISAM">MyISAM</option>
                <option value="MEMORY">MEMORY</option>
              </select>
            </div>
            <div class="col-md-4">
              <label class="form-label text-xs font-weight-bold text-uppercase">Collation</label>
              <select v-model="newTable.collation" class="form-select">
                <option value="utf8mb4_unicode_ci">utf8mb4_unicode_ci</option>
                <option value="utf8mb4_general_ci">utf8mb4_general_ci</option>
                <option value="utf8_general_ci">utf8_general_ci</option>
              </select>
            </div>
          </div>

          <!-- Columns Builder Grid -->
          <h6 class="font-weight-bolder text-dark mb-3">Columns Definition</h6>
          <div class="table-responsive border border-radius-lg mb-4" @wheel.stop>
            <table class="table align-items-center mb-0">
              <thead class="bg-gray-100">
                <tr>
                  <th class="ps-3 text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Name</th>
                  <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Type</th>
                  <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Length / Values</th>
                  <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Default</th>
                  <th class="text-center text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Nullable</th>
                  <th class="text-center text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">A_I</th>
                  <th class="text-center text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Primary</th>
                  <th style="width: 40px;"></th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="(c, idx) in newTable.columns" :key="idx">
                  <td class="ps-3">
                    <input v-model="c.name" type="text" class="form-control form-control-sm text-xs" placeholder="col_name" />
                  </td>
                  <td>
                    <select v-model="c.type" class="form-select form-select-sm text-xs">
                      <option value="INT">INT</option>
                      <option value="BIGINT">BIGINT</option>
                      <option value="VARCHAR">VARCHAR</option>
                      <option value="TEXT">TEXT</option>
                      <option value="LONGTEXT">LONGTEXT</option>
                      <option value="DATETIME">DATETIME</option>
                      <option value="TIMESTAMP">TIMESTAMP</option>
                      <option value="TINYINT">TINYINT (Bool)</option>
                      <option value="DECIMAL">DECIMAL</option>
                      <option value="JSON">JSON</option>
                    </select>
                  </td>
                  <td>
                    <input v-model="c.length" type="text" class="form-control form-control-sm text-xs" placeholder="255" />
                  </td>
                  <td>
                    <input v-model="c.default" type="text" class="form-control form-control-sm text-xs" placeholder="NULL or value" />
                  </td>
                  <td class="text-center">
                    <input type="checkbox" class="form-check-input" v-model="c.nullable" />
                  </td>
                  <td class="text-center">
                    <input type="checkbox" class="form-check-input" v-model="c.auto_increment" />
                  </td>
                  <td class="text-center">
                    <input type="checkbox" class="form-check-input" v-model="c.primary_key" />
                  </td>
                  <td>
                    <button class="btn btn-link text-danger p-0 m-0" @click="newTable.columns.splice(idx, 1)" :disabled="newTable.columns.length === 1">
                      <i class="material-symbols-rounded text-sm">remove_circle</i>
                    </button>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>

          <div class="d-flex justify-content-between align-items-center">
            <button class="btn btn-sm btn-outline-primary mb-0 border-radius-lg" @click="addColumnToNewTable">
              <i class="material-symbols-rounded text-xs me-1">add</i> Add Column
            </button>
            <button class="btn bg-gradient-primary mb-0 border-radius-lg px-4" @click="createTableAction" :disabled="creatingTable || !newTable.name.trim()">
              <span v-if="creatingTable" class="spinner-border spinner-border-sm me-1"></span>
              Create Table Now
            </button>
          </div>
        </div>

        <!-- Tab 5: Export / Import -->
        <div v-else-if="activeTab === 'export_import'" class="flex-grow-1 p-4 bg-white overflow-y-auto h-100" @wheel.stop>
          <div class="row g-4">
            <!-- Export Section -->
            <div class="col-md-6">
              <div class="p-4 border border-radius-xl bg-gray-50 h-100 shadow-sm">
                <div class="d-flex align-items-center mb-3">
                  <div class="icon-shape icon-sm bg-gradient-info text-white border-radius-lg text-center me-2">
                    <i class="material-symbols-rounded text-sm">download</i>
                  </div>
                  <h5 class="font-weight-bolder text-dark mb-0">Export Database</h5>
                </div>
                <p class="text-xs text-secondary mb-4">Download a full SQL dump or CSV export for <code>{{ database }}</code>.</p>

                <div class="mb-3">
                  <label class="form-label text-xs font-weight-bold text-uppercase">Format</label>
                  <select v-model="exportFormat" class="form-select">
                    <option value="sql">SQL Dump (.sql)</option>
                    <option value="csv">CSV File (.csv)</option>
                  </select>
                </div>

                <div class="mb-4">
                  <label class="form-label text-xs font-weight-bold text-uppercase">Target Table</label>
                  <select v-model="exportTable" class="form-select">
                    <option value="">Whole Database (All Tables)</option>
                    <option v-for="t in tables" :key="t.name" :value="t.name">{{ t.name }}</option>
                  </select>
                </div>

                <button class="btn bg-gradient-info w-100 mb-0 border-radius-lg" @click="downloadExport">
                  <i class="material-symbols-rounded text-sm me-1">download</i> Download Quick Export
                </button>

                <!-- Custom Multi-Table Export (phpMyAdmin Style) -->
                <div class="mt-4 pt-3 border-top">
                  <h6 class="font-weight-bold text-xs text-uppercase text-secondary mb-2">Custom Multi-Table Export</h6>
                  <div class="d-flex gap-3 mb-2">
                    <div class="form-check">
                      <input class="form-check-input" type="radio" value="sql" id="fmtSql" v-model="customExport.format">
                      <label class="form-check-label text-xs" for="fmtSql">SQL</label>
                    </div>
                    <div class="form-check">
                      <input class="form-check-input" type="radio" value="csv" id="fmtCsv" v-model="customExport.format">
                      <label class="form-check-label text-xs" for="fmtCsv">CSV</label>
                    </div>
                    <div class="form-check">
                      <input class="form-check-input" type="radio" value="json" id="fmtJson" v-model="customExport.format">
                      <label class="form-check-label text-xs" for="fmtJson">JSON</label>
                    </div>
                  </div>
                  <div class="d-flex gap-3 mb-3">
                    <div class="form-check">
                      <input class="form-check-input" type="radio" value="both" id="modeBoth" v-model="customExport.mode">
                      <label class="form-check-label text-xs" for="modeBoth">Structure & Data</label>
                    </div>
                    <div class="form-check">
                      <input class="form-check-input" type="radio" value="structure" id="modeStruct" v-model="customExport.mode">
                      <label class="form-check-label text-xs" for="modeStruct">Structure Only</label>
                    </div>
                    <div class="form-check">
                      <input class="form-check-input" type="radio" value="data" id="modeData" v-model="customExport.mode">
                      <label class="form-check-label text-xs" for="modeData">Data Only</label>
                    </div>
                  </div>
                  <div class="d-flex justify-content-between align-items-center mb-1">
                    <label class="form-label text-xxs font-weight-bold text-uppercase mb-0">Select Tables ({{ customExport.tables.length }} of {{ tables.length }})</label>
                    <div class="btn-group btn-group-sm">
                      <button class="btn btn-link text-xxs p-0 text-primary me-2" @click="customExport.tables = tables.map(t => t.name)">All</button>
                      <button class="btn btn-link text-xxs p-0 text-secondary" @click="customExport.tables = []">None</button>
                    </div>
                  </div>
                  <div class="overflow-y-auto border border-radius-lg p-2 bg-white mb-3" style="max-height: 120px;">
                    <div v-for="t in tables" :key="t.name" class="form-check py-0">
                      <input class="form-check-input" type="checkbox" :value="t.name" :id="`exp_tbl_${t.name}`" v-model="customExport.tables">
                      <label class="form-check-label text-xxs font-weight-bold" :for="`exp_tbl_${t.name}`">{{ t.name }}</label>
                    </div>
                  </div>
                  <button class="btn btn-sm btn-outline-info w-100 mb-0 border-radius-lg" @click="downloadCustomExport">
                    <i class="material-symbols-rounded text-xs me-1">download</i> Download Custom Export
                  </button>
                </div>
              </div>
            </div>

            <!-- Import Section -->
            <div class="col-md-6">
              <div class="p-4 border border-radius-xl bg-gray-50 h-100 shadow-sm">
                <div class="d-flex align-items-center mb-3">
                  <div class="icon-shape icon-sm bg-gradient-success text-white border-radius-lg text-center me-2">
                    <i class="material-symbols-rounded text-sm">upload</i>
                  </div>
                  <h5 class="font-weight-bolder text-dark mb-0">Import SQL Dump</h5>
                </div>
                <p class="text-xs text-secondary mb-4">Upload a <code>.sql</code> file to execute queries into <code>{{ database }}</code>.</p>

                <div class="mb-4">
                  <label class="form-label text-xs font-weight-bold text-uppercase">Select Dump File</label>
                  <input type="file" ref="importFileInput" class="form-control" accept=".sql,.txt" />
                </div>

                <button class="btn bg-gradient-success w-100 mb-0 border-radius-lg" @click="uploadImport" :disabled="importing">
                  <span v-if="importing" class="spinner-border spinner-border-sm me-1"></span>
                  <i v-else class="material-symbols-rounded text-sm me-1">upload</i>
                  {{ importing ? 'Importing SQL Dump...' : 'Import Dump Now' }}
                </button>
              </div>
            </div>
          </div>
        </div>

        <!-- Tab 6: Global Search & Replace -->
        <div v-else-if="activeTab === 'search_replace'" class="flex-grow-1 p-4 bg-white overflow-y-auto h-100" @wheel.stop>
          <div class="d-flex justify-content-between align-items-center mb-4 flex-wrap gap-2">
            <div>
              <h5 class="font-weight-bolder text-dark mb-0">Global Search & Replace</h5>
              <p class="text-xs text-secondary mb-0">Search strings across all tables or perform batch find-and-replace in `{{ database }}`.</p>
            </div>
            
            <div class="btn-group btn-group-sm bg-gray-100 p-1 border-radius-lg">
              <button class="btn btn-xs mb-0 border-radius-md" :class="searchReplaceTab === 'search' ? 'btn-primary' : 'btn-outline-white text-dark'" @click="searchReplaceTab = 'search'">
                <i class="material-symbols-rounded text-xs me-1">search</i> Search Across Tables
              </button>
              <button class="btn btn-xs mb-0 border-radius-md" :class="searchReplaceTab === 'replace' ? 'btn-primary' : 'btn-outline-white text-dark'" @click="searchReplaceTab = 'replace'">
                <i class="material-symbols-rounded text-xs me-1">find_replace</i> Find & Replace
              </button>
            </div>
          </div>

          <!-- Sub-Tab 1: Search -->
          <div v-if="searchReplaceTab === 'search'">
            <div class="card bg-gray-50 border p-3 border-radius-xl mb-4 shadow-sm">
              <div class="row g-3 align-items-end">
                <div class="col-md-8">
                  <label class="form-label text-xs font-weight-bold text-uppercase">Search Term</label>
                  <div class="input-group">
                    <span class="input-group-text bg-white"><i class="material-symbols-rounded text-sm">search</i></span>
                    <input v-model="globalSearchTerm" type="text" class="form-control" placeholder="Enter word, phrase, email, URL, or ID..." @keyup.enter="runGlobalSearch" />
                    <button v-if="globalSearchTerm" class="btn btn-outline-secondary mb-0" @click="globalSearchTerm = ''">
                      <i class="material-symbols-rounded text-xs">close</i>
                    </button>
                  </div>
                </div>
                <div class="col-md-4">
                  <button class="btn bg-gradient-primary w-100 mb-0" @click="runGlobalSearch" :disabled="searchingGlobal || !globalSearchTerm.trim()">
                    <span v-if="searchingGlobal" class="spinner-border spinner-border-sm me-1"></span>
                    <i v-else class="material-symbols-rounded text-sm me-1">search</i>
                    {{ searchingGlobal ? 'Searching All Tables...' : 'Search All Tables' }}
                  </button>
                </div>
              </div>
            </div>

            <!-- Search Results Summary -->
            <div v-if="globalSearchResults">
              <div class="d-flex justify-content-between align-items-center mb-3">
                <h6 class="font-weight-bold text-dark text-xs text-uppercase mb-0">
                  Search Results for "<span class="text-primary">{{ globalSearchResults.term }}</span>"
                  <span class="badge bg-success ms-2">{{ globalSearchResults.total_matches }} total matches</span>
                </h6>
              </div>

              <div v-if="globalSearchResults.results.length === 0" class="alert alert-secondary text-xs text-white p-3 border-radius-lg">
                No matches found across any tables in this database.
              </div>

              <div v-else class="table-responsive border border-radius-xl bg-white shadow-sm">
                <table class="table table-hover align-items-center mb-0">
                  <thead class="bg-gray-100">
                    <tr>
                      <th class="ps-3 text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Table</th>
                      <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Matches</th>
                      <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Scanned Columns</th>
                      <th class="text-center text-uppercase text-secondary text-xxs font-weight-bolder opacity-8" style="width: 140px;">Action</th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr v-for="res in globalSearchResults.results" :key="res.table">
                      <td class="ps-3 text-xs font-weight-bold text-dark">
                        <i class="material-symbols-rounded text-xs text-info align-middle me-1">table_rows</i>
                        {{ res.table }}
                      </td>
                      <td>
                        <span class="badge bg-gradient-success text-xxs">{{ res.matches }} matches</span>
                      </td>
                      <td class="text-xxs text-secondary">
                        <span class="text-truncate d-inline-block" style="max-width: 400px;" :title="res.columns.join(', ')">
                          {{ res.columns.slice(0, 5).join(', ') }}{{ res.columns.length > 5 ? ` +${res.columns.length - 5} more` : '' }}
                        </span>
                      </td>
                      <td class="text-center">
                        <button class="btn btn-xs btn-outline-primary mb-0 border-radius-lg" 
                          @click="activeTab = 'browse'; selectedTable = res.table; subView = 'data'; dataSearchQuery = globalSearchResults.term; loadTableData()">
                          <i class="material-symbols-rounded text-xxs me-1">visibility</i> Browse
                        </button>
                      </td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </div>
          </div>

          <!-- Sub-Tab 2: Find & Replace -->
          <div v-else-if="searchReplaceTab === 'replace'">
            <div class="alert alert-warning text-xs text-dark p-3 border-radius-lg mb-4">
              <i class="material-symbols-rounded text-sm align-middle me-1 text-warning">warning</i>
              <strong>Caution:</strong> Batch find-and-replace executes irreversible string replacements in your database text columns.
            </div>

            <div class="row g-4">
              <div class="col-md-6">
                <div class="card border shadow-sm p-4 border-radius-xl h-100">
                  <h6 class="font-weight-bolder text-dark mb-3">1. Replacement Values</h6>
                  
                  <div class="mb-3">
                    <label class="form-label text-xs font-weight-bold text-uppercase">Find String (Search)</label>
                    <input v-model="globalReplaceSearchTerm" type="text" class="form-control" placeholder="e.g. http://old-domain.com" />
                  </div>

                  <div class="mb-4">
                    <label class="form-label text-xs font-weight-bold text-uppercase">Replace With</label>
                    <input v-model="globalReplaceTerm" type="text" class="form-control" placeholder="e.g. https://new-domain.com" />
                  </div>

                  <button class="btn bg-gradient-danger w-100 mb-0 border-radius-lg" 
                    @click="runGlobalReplace" 
                    :disabled="replacingGlobal || !globalReplaceSearchTerm || selectedReplaceTables.length === 0">
                    <span v-if="replacingGlobal" class="spinner-border spinner-border-sm me-1"></span>
                    <i v-else class="material-symbols-rounded text-sm me-1">find_replace</i>
                    {{ replacingGlobal ? 'Replacing in Database...' : `Replace in ${selectedReplaceTables.length} Selected Tables` }}
                  </button>
                </div>
              </div>

              <div class="col-md-6">
                <div class="card border shadow-sm p-4 border-radius-xl h-100">
                  <div class="d-flex justify-content-between align-items-center mb-2">
                    <h6 class="font-weight-bolder text-dark mb-0">2. Select Tables</h6>
                    <div class="btn-group btn-group-sm">
                      <button class="btn btn-link text-xxs p-0 text-primary me-2" @click="selectedReplaceTables = tables.map(t => t.name)">Select All</button>
                      <button class="btn btn-link text-xxs p-0 text-secondary" @click="selectedReplaceTables = []">Clear</button>
                    </div>
                  </div>
                  <p class="text-xxs text-secondary mb-3">Check the tables you want to run replacements across.</p>

                  <div class="table-checklist overflow-y-auto border border-radius-lg p-2 bg-gray-50" style="max-height: 250px;">
                    <div v-for="t in tables" :key="t.name" class="form-check py-1">
                      <input class="form-check-input" type="checkbox" :value="t.name" :id="`repl_tbl_${t.name}`" v-model="selectedReplaceTables">
                      <label class="form-check-label text-xs font-weight-bold" :for="`repl_tbl_${t.name}`">
                        {{ t.name }} <span class="text-xxs text-secondary font-weight-normal">({{ t.rows }} rows)</span>
                      </label>
                    </div>
                  </div>
                </div>
              </div>
            </div>

            <!-- Replace Output Summary -->
            <div v-if="globalReplaceResult" class="mt-4">
              <div class="alert alert-success text-xs text-white p-3 border-radius-lg mb-3">
                <i class="material-symbols-rounded text-sm align-middle me-1">check_circle</i>
                {{ globalReplaceResult.message }}
              </div>
            </div>
          </div>
        </div>

        <!-- Tab 7: Processlist & Active Queries -->
        <div v-else-if="activeTab === 'processlist'" class="flex-grow-1 p-4 bg-white overflow-y-auto d-flex flex-column h-100" @wheel.stop>
          <div class="d-flex justify-content-between align-items-center mb-3 flex-wrap gap-2">
            <div>
              <h5 class="font-weight-bolder text-dark mb-0">MySQL Processlist & Active Queries</h5>
              <p class="text-xs text-secondary mb-0">Monitor currently running queries and kill runaway or locked database processes.</p>
            </div>
            
            <div class="d-flex align-items-center gap-3">
              <span class="badge bg-gradient-info text-xxs">{{ processlist.length }} Queries</span>
              <button class="btn btn-sm btn-outline-secondary mb-0 border-radius-lg" @click="loadProcesslist" :disabled="loadingProcesslist">
                <i class="material-symbols-rounded text-sm me-1" :class="{ 'spin-animation': loadingProcesslist }">refresh</i> Refresh
              </button>
            </div>
          </div>

          <div class="table-responsive flex-grow-1 border border-radius-xl bg-white shadow-sm overflow-y-auto">
            <div v-if="loadingProcesslist" class="text-center py-5">
              <div class="spinner-border text-primary" role="status"></div>
              <p class="text-xs text-secondary mt-2">Fetching live database processlist...</p>
            </div>

            <div v-else-if="processlist.length === 0" class="text-center py-5 text-muted">
              <i class="material-symbols-rounded text-secondary opacity-5 fs-1 mb-2">done_all</i>
              <h6 class="text-dark font-weight-bold">No Active Queries Running</h6>
              <p class="text-xs text-secondary mb-0">Server is currently idle with no hanging or active queries.</p>
            </div>

            <table v-else class="table table-hover align-items-center mb-0">
              <thead class="bg-gray-100 sticky-top">
                <tr>
                  <th class="ps-3 text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">ID</th>
                  <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">User / Host</th>
                  <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">DB</th>
                  <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Command</th>
                  <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Duration</th>
                  <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">State</th>
                  <th class="text-uppercase text-secondary text-xxs font-weight-bolder opacity-8">Query Info</th>
                  <th class="text-center text-uppercase text-secondary text-xxs font-weight-bolder opacity-8" style="width: 100px;">Action</th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="p in processlist" :key="p.id">
                  <td class="ps-3 font-monospace text-xs text-dark font-weight-bold">#{{ p.id }}</td>
                  <td class="text-xs text-secondary">
                    <span class="font-weight-bold text-dark">{{ p.user }}</span>@{{ p.host }}
                  </td>
                  <td class="text-xs text-info font-weight-bold">{{ p.db || '—' }}</td>
                  <td class="text-xs text-secondary font-mono">{{ p.command }}</td>
                  <td>
                    <span :class="p.time > 10 ? 'badge bg-danger' : (p.time > 2 ? 'badge bg-warning text-dark' : 'badge bg-success')" class="text-xxs">
                      {{ p.time }}s
                    </span>
                  </td>
                  <td class="text-xxs text-secondary text-truncate" style="max-width: 150px;" :title="p.state">{{ p.state || 'None' }}</td>
                  <td class="text-xs text-dark font-monospace text-truncate" style="max-width: 350px;" :title="p.info || ''">
                    {{ p.info || 'Sleep / Idle' }}
                  </td>
                  <td class="text-center">
                    <button class="btn btn-xs btn-danger mb-0 border-radius-lg" 
                      @click="killQueryProcess(p.id)" 
                      :disabled="killingProcessId === p.id">
                      <span v-if="killingProcessId === p.id" class="spinner-border spinner-border-sm me-1"></span>
                      <i v-else class="material-symbols-rounded text-xxs me-1">close</i> Kill
                    </button>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>

      </div>

    </div>

    <!-- Floating Foreign Key Quick Lookup Popover Card -->
    <div v-if="fkPopover.show" class="card shadow-2xl position-fixed bg-white border border-radius-xl p-3" 
      :style="{ top: fkPopover.y + 'px', left: fkPopover.x + 'px', zIndex: 10090, width: '280px' }">
      <div class="d-flex justify-content-between align-items-center mb-2 pb-2 border-bottom">
        <span class="text-xs font-weight-bolder text-dark">
          <i class="material-symbols-rounded text-info text-xs align-middle me-1">link</i>
          {{ fkPopover.refTable }} ({{ fkPopover.refCol }} = {{ fkPopover.refVal }})
        </span>
        <button class="btn btn-link text-secondary p-0 m-0 text-xs" @click="fkPopover.show = false">
          <i class="material-symbols-rounded text-xs">close</i>
        </button>
      </div>

      <div v-if="fkPopover.loading" class="text-center py-3">
        <div class="spinner-border spinner-border-sm text-info" role="status"></div>
        <span class="text-xxs text-secondary ms-2">Fetching referenced row...</span>
      </div>
      <div v-else-if="!fkPopover.data" class="text-center py-2 text-muted text-xs">
        No matching parent record found.
      </div>
      <div v-else class="overflow-y-auto" style="max-height: 200px;">
        <div v-for="(v, k) in fkPopover.data" :key="k" class="d-flex justify-content-between text-xxs py-1 border-bottom border-light">
          <span class="font-weight-bold text-secondary text-truncate me-2" style="max-width: 100px;">{{ k }}:</span>
          <span class="font-monospace text-dark text-truncate" :title="v">{{ v === null ? 'NULL' : v }}</span>
        </div>
      </div>
    </div>

    <!-- Add Index Modal -->
    <div v-if="showAddIndexModal" class="modal-backdrop fade show" style="z-index: 10050;"></div>
    <div v-if="showAddIndexModal" class="modal fade show d-block" style="z-index: 10051;">
      <div class="modal-dialog modal-dialog-centered">
        <div class="glass-card modal-content border-0 shadow-2xl bg-white p-3">
          <div class="modal-header border-0 pb-0">
            <h5 class="modal-title font-weight-bolder text-dark">
              <i class="material-symbols-rounded text-primary me-2 align-middle">add_circle</i>
              Add Index to {{ selectedTable }}
            </h5>
            <button type="button" class="btn-close" @click="showAddIndexModal = false"></button>
          </div>
          <div class="modal-body">
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Index Type</label>
              <select v-model="indexForm.type" class="form-select">
                <option value="INDEX">INDEX (Standard)</option>
                <option value="UNIQUE">UNIQUE</option>
                <option value="FULLTEXT">FULLTEXT</option>
              </select>
            </div>
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Index Name (Optional)</label>
              <input v-model="indexForm.name" type="text" class="form-control" placeholder="idx_col_name" />
            </div>
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Select Column(s)</label>
              <div class="p-2 border border-radius-lg max-height-150 overflow-y-auto">
                <div v-for="c in tableColumns" :key="c" class="form-check mb-1">
                  <input type="checkbox" class="form-check-input" :id="`idx_col_${c}`" :value="c" v-model="indexForm.columns" />
                  <label class="form-check-label text-xs font-weight-bold" :for="`idx_col_${c}`">{{ c }}</label>
                </div>
              </div>
            </div>
          </div>
          <div class="modal-footer border-0 pt-0">
            <button class="btn btn-link text-secondary mb-0" @click="showAddIndexModal = false">Cancel</button>
            <button class="btn bg-gradient-primary mb-0 border-radius-lg px-4" @click="saveAddIndex" :disabled="savingIndex || indexForm.columns.length === 0">
              <span v-if="savingIndex" class="spinner-border spinner-border-sm me-1"></span>
              Create Index
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Add Foreign Key Modal -->
    <div v-if="showAddFkModal" class="modal-backdrop fade show" style="z-index: 10050;"></div>
    <div v-if="showAddFkModal" class="modal fade show d-block" style="z-index: 10051;">
      <div class="modal-dialog modal-dialog-centered">
        <div class="glass-card modal-content border-0 shadow-2xl bg-white p-3">
          <div class="modal-header border-0 pb-0">
            <h5 class="modal-title font-weight-bolder text-dark">
              <i class="material-symbols-rounded text-info me-2 align-middle">link</i>
              Add Foreign Key Constraint to {{ selectedTable }}
            </h5>
            <button type="button" class="btn-close" @click="showAddFkModal = false"></button>
          </div>
          <div class="modal-body">
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Local Column</label>
              <select v-model="fkForm.column" class="form-select">
                <option value="">Select column...</option>
                <option v-for="c in tableColumns" :key="c" :value="c">{{ c }}</option>
              </select>
            </div>
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Referenced Table</label>
              <select v-model="fkForm.ref_table" class="form-select">
                <option value="">Select target table...</option>
                <option v-for="t in tables" :key="t.name" :value="t.name">{{ t.name }}</option>
              </select>
            </div>
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Referenced Column</label>
              <input v-model="fkForm.ref_column" type="text" class="form-control text-xs" placeholder="id" />
            </div>
            <div class="row g-2 mb-3">
              <div class="col-md-6">
                <label class="form-label text-xs font-weight-bold text-uppercase">ON DELETE</label>
                <select v-model="fkForm.on_delete" class="form-select text-xs">
                  <option value="RESTRICT">RESTRICT</option>
                  <option value="CASCADE">CASCADE</option>
                  <option value="SET NULL">SET NULL</option>
                  <option value="NO ACTION">NO ACTION</option>
                </select>
              </div>
              <div class="col-md-6">
                <label class="form-label text-xs font-weight-bold text-uppercase">ON UPDATE</label>
                <select v-model="fkForm.on_update" class="form-select text-xs">
                  <option value="RESTRICT">RESTRICT</option>
                  <option value="CASCADE">CASCADE</option>
                  <option value="SET NULL">SET NULL</option>
                  <option value="NO ACTION">NO ACTION</option>
                </select>
              </div>
            </div>
          </div>
          <div class="modal-footer border-0 pt-0">
            <button class="btn btn-link text-secondary mb-0" @click="showAddFkModal = false">Cancel</button>
            <button class="btn bg-gradient-info mb-0 border-radius-lg px-4" @click="saveAddForeignKey" :disabled="savingFk || !fkForm.column || !fkForm.ref_table">
              <span v-if="savingFk" class="spinner-border spinner-border-sm me-1"></span>
              Add Foreign Key
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Production Safety Guard Modal -->
    <div v-if="safetyGuard.show" class="modal-backdrop fade show" style="z-index: 10050;"></div>
    <div v-if="safetyGuard.show" class="modal fade show d-block" style="z-index: 10051;">
      <div class="modal-dialog modal-dialog-centered">
        <div class="glass-card modal-content border-0 shadow-2xl bg-white p-3">
          <div class="modal-header border-0 pb-0">
            <h5 class="modal-title font-weight-bolder text-danger">
              <i class="material-symbols-rounded text-danger me-2 align-middle">warning</i>
              Confirm Destructive Action
            </h5>
            <button type="button" class="btn-close" @click="safetyGuard.show = false"></button>
          </div>
          <div class="modal-body text-center py-4">
            <!-- Drop All Tables Mode -->
            <template v-if="safetyGuard.action === 'drop_all'">
              <div class="alert alert-danger text-white text-xs mb-3 p-2 border-radius-md text-start">
                <i class="material-symbols-rounded text-sm align-middle me-1">warning</i>
                <strong>DANGER:</strong> You are about to drop <strong>ALL {{ tables.length }} tables and views</strong> in database <code>{{ database }}</code>.
              </div>
              <p class="text-xs text-secondary mb-2">
                Foreign key checks will be disabled during deletion. All data, structure, indexes, and constraints will be permanently destroyed.
              </p>
              <label class="form-label text-xs font-weight-bold text-uppercase">Type <code>{{ database }}</code> to confirm:</label>
              <input v-model="safetyGuard.confirmInput" type="text" class="form-control text-center font-weight-bold text-danger border-danger" :placeholder="database" />
            </template>

            <!-- Truncate All Tables Mode -->
            <template v-else-if="safetyGuard.action === 'truncate_all'">
              <div class="alert alert-warning text-white text-xs mb-3 p-2 border-radius-md text-start">
                <i class="material-symbols-rounded text-sm align-middle me-1">warning</i>
                <strong>WARNING:</strong> You are about to truncate <strong>ALL {{ tables.length }} tables</strong> in database <code>{{ database }}</code>.
              </div>
              <p class="text-xs text-secondary mb-2">
                Foreign key checks will be disabled during truncation. All records will be wiped clean while preserving table structures.
              </p>
              <label class="form-label text-xs font-weight-bold text-uppercase">Type <code>{{ database }}</code> to confirm:</label>
              <input v-model="safetyGuard.confirmInput" type="text" class="form-control text-center font-weight-bold text-warning border-warning" :placeholder="database" />
            </template>

            <!-- Single Table Drop/Truncate Mode -->
            <template v-else>
              <p class="text-xs text-secondary mb-3">
                You are about to <strong class="text-danger uppercase">{{ safetyGuard.action }}</strong> the table <code>{{ safetyGuard.targetTable }}</code>.
                Foreign key checks will be safely handled. This action cannot be undone.
              </p>
              <label class="form-label text-xs font-weight-bold text-uppercase">Type <code>{{ safetyGuard.targetTable }}</code> to confirm:</label>
              <input v-model="safetyGuard.confirmInput" type="text" class="form-control text-center font-weight-bold text-danger border-danger" placeholder="table_name" />
            </template>
          </div>
          <div class="modal-footer border-0 pt-0">
            <button class="btn btn-link text-secondary mb-0" @click="safetyGuard.show = false" :disabled="executingSafetyAction">Cancel</button>
            <button class="btn bg-gradient-danger mb-0 border-radius-lg px-4" @click="executeSafetyAction" :disabled="safetyGuard.confirmInput !== safetyGuard.targetTable || executingSafetyAction">
              <span v-if="executingSafetyAction" class="spinner-border spinner-border-sm me-1"></span>
              Confirm {{ safetyGuard.action === 'drop_all' ? 'DROP ALL TABLES' : (safetyGuard.action === 'truncate_all' ? 'TRUNCATE ALL' : safetyGuard.action.toUpperCase()) }} Now
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Insert / Edit Row Modal -->
    <div v-if="showRowModal" class="modal-backdrop fade show" style="z-index: 10050;"></div>
    <div v-if="showRowModal" class="modal fade show d-block" style="z-index: 10051;">
      <div class="modal-dialog modal-dialog-centered modal-lg">
        <div class="glass-card modal-content border-0 shadow-2xl bg-white p-3">
          <div class="modal-header border-0 pb-0">
            <h5 class="modal-title font-weight-bolder text-dark">
              <i class="material-symbols-rounded text-primary me-2 align-middle">{{ isEditingRow ? 'edit' : 'add_circle' }}</i>
              {{ isEditingRow ? 'Edit Row' : 'Insert New Row' }}
            </h5>
            <button type="button" class="btn-close" @click="showRowModal = false"></button>
          </div>
          <div class="modal-body overflow-y-auto" style="max-height: 450px;">
            <div class="row g-3">
              <div v-for="c in tableColumns" :key="c" class="col-md-6">
                <label class="form-label text-xs font-weight-bold text-dark mb-1">
                  {{ c }}
                  <span v-if="primaryKeys.includes(c)" class="badge bg-primary text-white text-xxs ms-1">PK</span>
                </label>
                <input v-model="rowFormData[c]" type="text" class="form-control text-xs" :placeholder="c" />
              </div>
            </div>
          </div>
          <div class="modal-footer border-0 pt-0">
            <button class="btn btn-link text-secondary mb-0" @click="showRowModal = false">Cancel</button>
            <button class="btn bg-gradient-primary mb-0 border-radius-lg px-4" @click="saveRowAction" :disabled="savingRow">
              <span v-if="savingRow" class="spinner-border spinner-border-sm me-1"></span>
              {{ isEditingRow ? 'Update Row' : 'Insert Row' }}
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Edit Column Modal -->
    <div v-if="showEditColumnModal" class="modal-backdrop fade show" style="z-index: 10050;"></div>
    <div v-if="showEditColumnModal" class="modal fade show d-block" style="z-index: 10051;">
      <div class="modal-dialog modal-dialog-centered">
        <div class="glass-card modal-content border-0 shadow-2xl bg-white p-3">
          <div class="modal-header border-0 pb-0">
            <h5 class="modal-title font-weight-bolder text-dark">
              <i class="material-symbols-rounded text-info me-2 align-middle">edit</i>
              Edit Column: {{ columnForm.column }}
            </h5>
            <button type="button" class="btn-close" @click="showEditColumnModal = false"></button>
          </div>
          <div class="modal-body">
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Column Name</label>
              <input v-model="columnForm.new_name" type="text" class="form-control" />
            </div>
            <div class="row g-2 mb-3">
              <div class="col-md-6">
                <label class="form-label text-xs font-weight-bold text-uppercase">Data Type</label>
                <select v-model="columnForm.type" class="form-select">
                  <option value="VARCHAR">VARCHAR</option>
                  <option value="INT">INT</option>
                  <option value="BIGINT">BIGINT</option>
                  <option value="TINYINT">TINYINT (Bool)</option>
                  <option value="TEXT">TEXT</option>
                  <option value="LONGTEXT">LONGTEXT</option>
                  <option value="DATETIME">DATETIME</option>
                  <option value="TIMESTAMP">TIMESTAMP</option>
                  <option value="DECIMAL">DECIMAL</option>
                  <option value="JSON">JSON</option>
                  <option value="ENUM">ENUM</option>
                </select>
              </div>
              <div class="col-md-6">
                <label class="form-label text-xs font-weight-bold text-uppercase">Length / Values</label>
                <input v-model="columnForm.length" type="text" class="form-control" placeholder="e.g. 255 or 10,2" />
              </div>
            </div>
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Default Value</label>
              <input v-model="columnForm.default" type="text" class="form-control" placeholder="NULL or default value" />
            </div>
            <div class="d-flex align-items-center gap-4 mb-3">
              <div class="form-check mb-0">
                <input v-model="columnForm.nullable" type="checkbox" class="form-check-input" id="colNull" />
                <label class="form-check-label text-xs font-weight-bold" for="colNull">Allow NULL</label>
              </div>
              <div class="form-check mb-0">
                <input v-model="columnForm.auto_increment" type="checkbox" class="form-check-input" id="colAi" />
                <label class="form-check-label text-xs font-weight-bold" for="colAi">Auto Increment</label>
              </div>
            </div>
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Comment</label>
              <input v-model="columnForm.comment" type="text" class="form-control text-xs" placeholder="Optional column comment" />
            </div>
          </div>
          <div class="modal-footer border-0 pt-0">
            <button class="btn btn-link text-secondary mb-0" @click="showEditColumnModal = false">Cancel</button>
            <button class="btn bg-gradient-primary mb-0 border-radius-lg px-4" @click="saveEditColumn" :disabled="savingColumn">
              <span v-if="savingColumn" class="spinner-border spinner-border-sm me-1"></span>
              Update Column Structure
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Add Column Modal -->
    <div v-if="showAddColumnModal" class="modal-backdrop fade show" style="z-index: 10050;"></div>
    <div v-if="showAddColumnModal" class="modal fade show d-block" style="z-index: 10051;">
      <div class="modal-dialog modal-dialog-centered">
        <div class="glass-card modal-content border-0 shadow-2xl bg-white p-3">
          <div class="modal-header border-0 pb-0">
            <h5 class="modal-title font-weight-bolder text-dark">
              <i class="material-symbols-rounded text-primary me-2 align-middle">add_circle</i>
              Add New Column to {{ selectedTable }}
            </h5>
            <button type="button" class="btn-close" @click="showAddColumnModal = false"></button>
          </div>
          <div class="modal-body">
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Column Name</label>
              <input v-model="columnForm.name" type="text" class="form-control" placeholder="new_column_name" />
            </div>
            <div class="row g-2 mb-3">
              <div class="col-md-6">
                <label class="form-label text-xs font-weight-bold text-uppercase">Data Type</label>
                <select v-model="columnForm.type" class="form-select">
                  <option value="VARCHAR">VARCHAR</option>
                  <option value="INT">INT</option>
                  <option value="BIGINT">BIGINT</option>
                  <option value="TINYINT">TINYINT (Bool)</option>
                  <option value="TEXT">TEXT</option>
                  <option value="LONGTEXT">LONGTEXT</option>
                  <option value="DATETIME">DATETIME</option>
                  <option value="TIMESTAMP">TIMESTAMP</option>
                  <option value="DECIMAL">DECIMAL</option>
                  <option value="JSON">JSON</option>
                  <option value="ENUM">ENUM</option>
                </select>
              </div>
              <div class="col-md-6">
                <label class="form-label text-xs font-weight-bold text-uppercase">Length / Values</label>
                <input v-model="columnForm.length" type="text" class="form-control" placeholder="e.g. 255" />
              </div>
            </div>
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Position</label>
              <select v-model="columnForm.position" class="form-select">
                <option value="">At End of Table</option>
                <option value="FIRST">At Beginning (FIRST)</option>
                <option v-for="c in tableColumns" :key="c" :value="c">After {{ c }}</option>
              </select>
            </div>
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Default Value</label>
              <input v-model="columnForm.default" type="text" class="form-control" placeholder="NULL or default value" />
            </div>
            <div class="d-flex align-items-center gap-4 mb-3">
              <div class="form-check mb-0">
                <input v-model="columnForm.nullable" type="checkbox" class="form-check-input" id="addColNull" />
                <label class="form-check-label text-xs font-weight-bold" for="addColNull">Allow NULL</label>
              </div>
              <div class="form-check mb-0">
                <input v-model="columnForm.auto_increment" type="checkbox" class="form-check-input" id="addColAi" />
                <label class="form-check-label text-xs font-weight-bold" for="addColAi">Auto Increment</label>
              </div>
            </div>
          </div>
          <div class="modal-footer border-0 pt-0">
            <button class="btn btn-link text-secondary mb-0" @click="showAddColumnModal = false">Cancel</button>
            <button class="btn bg-gradient-primary mb-0 border-radius-lg px-4" @click="saveAddColumn" :disabled="savingColumn || !columnForm.name.trim()">
              <span v-if="savingColumn" class="spinner-border spinner-border-sm me-1"></span>
              Add Column Now
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Table Settings Modal -->
    <div v-if="showAlterTableModal" class="modal-backdrop fade show" style="z-index: 10050;"></div>
    <div v-if="showAlterTableModal" class="modal fade show d-block" style="z-index: 10051;">
      <div class="modal-dialog modal-dialog-centered">
        <div class="glass-card modal-content border-0 shadow-2xl bg-white p-3">
          <div class="modal-header border-0 pb-0">
            <h5 class="modal-title font-weight-bolder text-dark">
              <i class="material-symbols-rounded text-secondary me-2 align-middle">settings</i>
              Table Settings: {{ selectedTable }}
            </h5>
            <button type="button" class="btn-close" @click="showAlterTableModal = false"></button>
          </div>
          <div class="modal-body">
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Rename Table</label>
              <input v-model="alterTableForm.new_name" type="text" class="form-control" />
            </div>
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Engine</label>
              <select v-model="alterTableForm.engine" class="form-select">
                <option value="InnoDB">InnoDB</option>
                <option value="MyISAM">MyISAM</option>
                <option value="MEMORY">MEMORY</option>
              </select>
            </div>
            <div class="mb-3">
              <label class="form-label text-xs font-weight-bold text-uppercase">Collation</label>
              <select v-model="alterTableForm.collation" class="form-select">
                <option value="utf8mb4_unicode_ci">utf8mb4_unicode_ci</option>
                <option value="utf8mb4_general_ci">utf8mb4_general_ci</option>
                <option value="utf8_general_ci">utf8_general_ci</option>
              </select>
            </div>
          </div>
          <div class="modal-footer border-0 pt-0">
            <button class="btn btn-link text-secondary mb-0" @click="showAlterTableModal = false">Cancel</button>
            <button class="btn bg-gradient-primary mb-0 border-radius-lg px-4" @click="saveAlterTableProps" :disabled="savingTableProps">
              <span v-if="savingTableProps" class="spinner-border spinner-border-sm me-1"></span>
              Save Table Properties
            </button>
          </div>
        </div>
      </div>
    </div>

  </MainLayout>
</template>

<script setup>
import { ref, computed, watch, onMounted, nextTick } from 'vue'
import { Head } from '@inertiajs/vue3'
import MainLayout from '@/Layouts/MainLayout.vue'
import axios from 'axios'
import { extractTargetQuery } from '@/utils/sqlHelper'

const props = defineProps({
  database: String,
  token: String,
  engine: {
    type: String,
    default: 'mysql'
  }
})

// Automatically append engine parameter to all Database Manager API requests
axios.interceptors.request.use((config) => {
  if (config.url && config.url.includes('/database/manager/')) {
    config.params = config.params || {}
    if (!config.params.engine && props.engine) {
      config.params.engine = props.engine
    }
    if (config.data && typeof config.data === 'object' && !(config.data instanceof FormData)) {
      if (!config.data.engine && props.engine) {
        config.data.engine = props.engine
      }
    }
  }
  return config
})

const activeTab = ref('browse')
const subView = ref('data')
const tableSearchQuery = ref('')
const selectedTable = ref('')
const tables = ref([])
const loadingTables = ref(false)

const tableColumns = ref([])
const primaryKeys = ref([])
const tableRows = ref([])
const totalRows = ref(0)
const currentPage = ref(1)
const perPage = ref(25)
const totalPages = computed(() => Math.ceil(totalRows.value / perPage.value))

const sortCol = ref('')
const sortDir = ref('ASC')
const dataSearchQuery = ref('')
const dataSearchCol = ref('')

const loadingData = ref(false)
const selectedRows = ref([])
const allRowsSelected = ref(false)

// Schema
const tableSchema = ref(null)
const loadingSchema = ref(false)

// Inline Editing
const inlineEditCell = ref({ rowIndex: null, colName: null, value: '' })
const inlineInputRef = ref(null)

// Foreign Key Popover
const fkPopover = ref({ show: false, x: 0, y: 0, refTable: '', refCol: '', refVal: '', data: null, loading: false })

// Index & FK Builder Modals
const showAddIndexModal = ref(false)
const savingIndex = ref(false)
const indexForm = ref({ name: '', type: 'INDEX', columns: [] })

const showAddFkModal = ref(false)
const savingFk = ref(false)
const fkForm = ref({ constraint_name: '', column: '', ref_table: '', ref_column: 'id', on_delete: 'RESTRICT', on_update: 'RESTRICT' })

// Destructive Action Safety Guard
const safetyGuard = ref({ show: false, action: 'drop', targetTable: '', confirmInput: '' })
const executingSafetyAction = ref(false)

// ER Designer
const designerTables = ref([])
const designerRelationships = ref([])
const loadingDesigner = ref(false)
const tablePositions = ref({})
const designerZoom = ref(1)
const isDraggingTable = ref(false)
const draggingTableName = ref(null)
const dragOffset = ref({ x: 0, y: 0 })
const designerCanvasRef = ref(null)

const designerCanvasWidth = computed(() => {
  let maxX = 1200
  Object.values(tablePositions.value).forEach(pos => {
    if (pos.x + 300 > maxX) maxX = pos.x + 300
  })
  return maxX + 300
})

const designerCanvasHeight = computed(() => {
  let maxY = 800
  Object.values(tablePositions.value).forEach(pos => {
    if (pos.y + 350 > maxY) maxY = pos.y + 350
  })
  return maxY + 300
})

// Column & Structure Editing Modals
const showAddColumnModal = ref(false)
const showEditColumnModal = ref(false)
const showAlterTableModal = ref(false)
const savingColumn = ref(false)
const savingTableProps = ref(false)

const columnForm = ref({
  column: '',
  name: '',
  new_name: '',
  type: 'VARCHAR',
  length: '255',
  nullable: true,
  default: null,
  auto_increment: false,
  comment: '',
  position: ''
})

const alterTableForm = ref({
  new_name: '',
  engine: 'InnoDB',
  collation: 'utf8mb4_unicode_ci'
})

// SQL Console & History
const sqlQuery = ref('')
const sqlTextarea = ref(null)
const sqlResult = ref(null)
const executingSql = ref(false)
const exportingSqlPdf = ref(false)
const showSqlHistoryDrawer = ref(false)
const sqlHistory = ref([])
const explainingSql = ref(false)
const explainResult = ref(null)

// Table Operations (phpMyAdmin style)
const operationResult = ref(null)
const operatingTable = ref(false)
const copyTableForm = ref({ new_name: '', mode: 'structure_and_data', target_name: '' })
const copyingTable = ref(false)
const autoIncForm = ref({ value: null })
const savingAutoInc = ref(false)

// Custom Multi-Table Exporter
const customExport = ref({
  tables: [],
  format: 'sql',
  mode: 'both',
  drop_tables: true
})

// Global Search & Replace Across Database
const searchReplaceTab = ref('search')
const globalSearchTerm = ref('')
const searchingGlobal = ref(false)
const globalSearchResults = ref(null)
const selectedSearchTables = ref([])

const globalReplaceSearchTerm = ref('')
const globalReplaceTerm = ref('')
const replacingGlobal = ref(false)
const globalReplaceResult = ref(null)
const selectedReplaceTables = ref([])

// Processlist & Active Queries Monitor
const processlist = ref([])
const loadingProcesslist = ref(false)
const killingProcessId = ref(null)

// Create Table
const newTable = ref({
  name: '',
  engine: 'InnoDB',
  collation: 'utf8mb4_unicode_ci',
  columns: [
    { name: 'id', type: 'BIGINT', length: '', nullable: false, auto_increment: true, primary_key: true, default: null },
    { name: 'created_at', type: 'DATETIME', length: '', nullable: true, auto_increment: false, primary_key: false, default: 'CURRENT_TIMESTAMP' }
  ]
})
const creatingTable = ref(false)

// Export / Import
const exportFormat = ref('sql')
const exportTable = ref('')
const importFileInput = ref(null)
const importing = ref(false)

// Row Insert/Edit Modal
const showRowModal = ref(false)
const isEditingRow = ref(false)
const rowFormData = ref({})
const originalRowData = ref({})
const savingRow = ref(false)

// Alert
const alert = ref({ show: false, type: 'success', message: '' })

const filteredTables = computed(() => {
  if (!tableSearchQuery.value) return tables.value
  const q = tableSearchQuery.value.toLowerCase()
  return tables.value.filter(t => t.name.toLowerCase().includes(q))
})

const currentTableObject = computed(() => {
  return tables.value.find(t => t.name === selectedTable.value) || null
})

onMounted(() => {
  if (props.database) {
    loadTables()
    loadSqlHistory()
  }
})

watch(selectedTable, (val) => {
  if (val) {
    currentPage.value = 1
    selectedRows.value = []
    operationResult.value = null
    copyTableForm.value.new_name = `${val}_copy`
    copyTableForm.value.target_name = `${val}_copy`
    const tbl = tables.value.find(t => t.name === val)
    if (tbl) {
      autoIncForm.value.value = tbl.auto_increment || null
    }
    loadTableData()
    loadTableSchema()
  }
})

const showAlert = (type, message) => {
  alert.value = { show: true, type, message }
  setTimeout(() => alert.value.show = false, 5000)
}

const loadTables = async () => {
  if (!props.database) return
  try {
    loadingTables.value = true
    const response = await axios.get(`/database/manager/${props.database}/tables`)
    tables.value = response.data.tables || []
    if (tables.value.length > 0 && !selectedTable.value) {
      selectedTable.value = tables.value[0].name
    }
    if (selectedTable.value) {
      const cur = tables.value.find(t => t.name === selectedTable.value)
      if (cur) {
        autoIncForm.value.value = cur.auto_increment || null
      }
    }
    if (customExport.value.tables.length === 0) {
      customExport.value.tables = tables.value.map(t => t.name)
    }
    if (selectedReplaceTables.value.length === 0) {
      selectedReplaceTables.value = tables.value.map(t => t.name)
    }
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to load database tables')
  } finally {
    loadingTables.value = false
  }
}

const selectTable = (name) => {
  selectedTable.value = name
}

const loadTableData = async () => {
  if (!props.database || !selectedTable.value) return
  try {
    loadingData.value = true
    const response = await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/data`, {
      page: currentPage.value,
      per_page: perPage.value,
      sort_col: sortCol.value,
      sort_dir: sortDir.value,
      search_query: dataSearchQuery.value,
      search_col: dataSearchCol.value
    })
    tableColumns.value = response.data.columns || []
    primaryKeys.value = response.data.primary_keys || []
    tableRows.value = response.data.rows || []
    totalRows.value = response.data.total_rows || 0
    selectedRows.value = []
    allRowsSelected.value = false
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to load table rows')
  } finally {
    loadingData.value = false
  }
}

const loadTableSchema = async () => {
  if (!props.database || !selectedTable.value) return
  try {
    loadingSchema.value = true
    const response = await axios.get(`/database/manager/${props.database}/tables/${selectedTable.value}/schema`)
    tableSchema.value = response.data
  } catch (err) {
    showAlert('danger', 'Failed to load schema')
  } finally {
    loadingSchema.value = false
  }
}

// Inline Cell Editing
const startInlineEdit = (rowIndex, colName, val) => {
  inlineEditCell.value = { rowIndex, colName, value: val === null ? '' : val }
  nextTick(() => {
    if (inlineInputRef.value && inlineInputRef.value[0]) {
      inlineInputRef.value[0].focus()
    }
  })
}

const cancelInlineEdit = () => {
  inlineEditCell.value = { rowIndex: null, colName: null, value: '' }
}

const saveInlineEdit = async (row, colName) => {
  if (inlineEditCell.value.rowIndex === null) return
  const newVal = inlineEditCell.value.value
  const oldVal = row[colName]
  if (newVal === oldVal) {
    cancelInlineEdit()
    return
  }

  try {
    let whereDict = {}
    if (primaryKeys.value.length > 0) {
      primaryKeys.value.forEach(pk => whereDict[pk] = row[pk])
    } else {
      whereDict = row
    }

    await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/cell/update`, {
      where: whereDict,
      column: colName,
      value: newVal
    })
    row[colName] = newVal
    showAlert('success', `Cell updated (${colName})`)
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Inline edit failed')
  } finally {
    cancelInlineEdit()
  }
}

// Foreign Key Helper & Quick Lookup Popover
const getFkConstraint = (tableName, colName) => {
  if (!tableSchema.value || !tableSchema.value.foreign_keys) return null
  return tableSchema.value.foreign_keys.find(fk => fk.COLUMN_NAME === colName)
}

const openFkLookup = async (refTable, refCol, val, e) => {
  if (val === null || val === '') return
  const rect = e.target.getBoundingClientRect()
  fkPopover.value = {
    show: true,
    x: Math.min(window.innerWidth - 300, rect.left),
    y: Math.min(window.innerHeight - 250, rect.bottom + 5),
    refTable,
    refCol,
    refVal: val,
    data: null,
    loading: true
  }

  try {
    const response = await axios.post(`/database/manager/${props.database}/tables/${refTable}/fk-lookup`, {
      column: refCol,
      val: val
    })
    fkPopover.value.data = response.data.row || null
  } catch (err) {
    fkPopover.value.data = null
  } finally {
    fkPopover.value.loading = false
  }
}

// Index Builder Handlers
const openAddIndexModal = () => {
  indexForm.value = { name: '', type: 'INDEX', columns: [] }
  showAddIndexModal.value = true
}

const saveAddIndex = async () => {
  try {
    savingIndex.value = true
    await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/index/add`, indexForm.value)
    showAlert('success', 'Index created successfully')
    showAddIndexModal.value = false
    loadTableSchema()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to add index')
  } finally {
    savingIndex.value = false
  }
}

const saveDropIndex = async (indexName) => {
  if (!confirm(`Drop index '${indexName}' from table '${selectedTable.value}'?`)) return
  try {
    await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/index/drop`, {
      index_name: indexName
    })
    showAlert('success', `Index '${indexName}' dropped`)
    loadTableSchema()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to drop index')
  }
}

// Foreign Key Builder Handlers
const openAddFkModal = () => {
  fkForm.value = { constraint_name: '', column: '', ref_table: '', ref_column: 'id', on_delete: 'RESTRICT', on_update: 'RESTRICT' }
  showAddFkModal.value = true
}

const saveAddForeignKey = async () => {
  try {
    savingFk.value = true
    await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/foreign-key/add`, fkForm.value)
    showAlert('success', 'Foreign key constraint added')
    showAddFkModal.value = false
    loadTableSchema()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to add foreign key')
  } finally {
    savingFk.value = false
  }
}

const saveDropForeignKey = async (constraintName) => {
  if (!confirm(`Drop foreign key constraint '${constraintName}'?`)) return
  try {
    await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/foreign-key/drop`, {
      constraint_name: constraintName
    })
    showAlert('success', `Foreign key '${constraintName}' dropped`)
    loadTableSchema()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to drop foreign key')
  }
}

// Destructive Action Safety Guard
const openSafetyGuard = (action, tName) => {
  safetyGuard.value = {
    show: true,
    action: action, // 'drop', 'truncate', 'drop_all', 'truncate_all'
    targetTable: tName,
    confirmInput: ''
  }
}

const executeSafetyAction = async () => {
  if (safetyGuard.value.confirmInput !== safetyGuard.value.targetTable) return
  const tName = safetyGuard.value.targetTable
  const action = safetyGuard.value.action

  if (action === 'truncate') {
    safetyGuard.value.show = false
    confirmTruncateTable(tName)
  } else if (action === 'drop') {
    safetyGuard.value.show = false
    confirmDropTable(tName)
  } else if (action === 'drop_all') {
    try {
      executingSafetyAction.value = true
      const res = await axios.post(`/database/manager/${props.database}/tables/drop-all`)
      safetyGuard.value.show = false
      showAlert('success', res.data.message || 'All tables and views dropped successfully')
      selectedTable.value = ''
      loadTables()
    } catch (err) {
      showAlert('danger', err.response?.data?.error || 'Failed to drop all tables')
    } finally {
      executingSafetyAction.value = false
    }
  } else if (action === 'truncate_all') {
    try {
      executingSafetyAction.value = true
      const res = await axios.post(`/database/manager/${props.database}/tables/truncate-all`)
      safetyGuard.value.show = false
      showAlert('success', res.data.message || 'All tables truncated successfully')
      if (selectedTable.value) {
        loadTableData()
      }
      loadTables()
    } catch (err) {
      showAlert('danger', err.response?.data?.error || 'Failed to truncate all tables')
    } finally {
      executingSafetyAction.value = false
    }
  }
}

// ER Designer Methods & Persistence & Export
const loadDesignerSchema = async () => {
  if (!props.database) return
  try {
    loadingDesigner.value = true
    const response = await axios.get(`/database/manager/${props.database}/designer`)
    designerTables.value = response.data.tables || []
    designerRelationships.value = response.data.relationships || []
    
    // Restore saved layout or auto arrange
    const savedLayout = localStorage.getItem(`nimbus_er_layout_${props.database}`)
    if (savedLayout) {
      try {
        tablePositions.value = JSON.parse(savedLayout)
      } catch (e) {
        autoArrangeDesigner()
      }
    } else {
      autoArrangeDesigner()
    }
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to load ER diagram schema')
  } finally {
    loadingDesigner.value = false
  }
}

const autoArrangeDesigner = () => {
  const positions = {}
  const cols = 4
  const colWidth = 280
  const rowHeight = 260
  
  designerTables.value.forEach((t, i) => {
    const col = i % cols
    const row = Math.floor(i / cols)
    positions[t.name] = {
      x: 40 + col * colWidth,
      y: 40 + row * rowHeight
    }
  })
  tablePositions.value = positions
  saveErLayout()
}

const saveErLayout = () => {
  localStorage.setItem(`nimbus_er_layout_${props.database}`, JSON.stringify(tablePositions.value))
}

const resetDesignerLayout = () => {
  designerZoom.value = 1
  autoArrangeDesigner()
}

const exportErDiagramSvg = () => {
  if (!designerCanvasRef.value) return
  const svgElem = designerCanvasRef.value.querySelector('svg')
  if (!svgElem) return
  const svgData = new XMLSerializer().serializeToString(svgElem)
  const blob = new Blob([svgData], { type: 'image/svg+xml;charset=utf-8' })
  const url = URL.createObjectURL(blob)
  const a = document.createElement('a')
  a.href = url
  a.download = `${props.database}_er_diagram.svg`
  a.click()
  URL.revokeObjectURL(url)
  showAlert('success', 'ER Diagram exported as SVG')
}

const isColumnForeignKey = (tableName, colName) => {
  return designerRelationships.value.some(r => r.from_table === tableName && r.from_column === colName)
}

const startDraggingTable = (tName, e) => {
  isDraggingTable.value = true
  draggingTableName.value = tName
  const currentPos = tablePositions.value[tName] || { x: 50, y: 50 }
  dragOffset.value = {
    x: e.clientX - currentPos.x * designerZoom.value,
    y: e.clientY - currentPos.y * designerZoom.value
  }
}

const handleCanvasMouseMove = (e) => {
  if (!isDraggingTable.value || !draggingTableName.value) return
  const name = draggingTableName.value
  tablePositions.value[name] = {
    x: Math.max(10, (e.clientX - dragOffset.value.x) / designerZoom.value),
    y: Math.max(10, (e.clientY - dragOffset.value.y) / designerZoom.value)
  }
}

const handleCanvasMouseUp = () => {
  if (isDraggingTable.value) {
    saveErLayout()
  }
  isDraggingTable.value = false
  draggingTableName.value = null
}

const getRelationshipPath = (rel) => {
  const fromPos = tablePositions.value[rel.from_table] || { x: 50, y: 50 }
  const toPos = tablePositions.value[rel.to_table] || { x: 300, y: 50 }

  const x1 = fromPos.x + 230
  const y1 = fromPos.y + 60
  const x2 = toPos.x
  const y2 = toPos.y + 60

  const dx = Math.abs(x2 - x1) / 2
  return `M ${x1} ${y1} C ${x1 + dx} ${y1}, ${x2 - dx} ${y2}, ${x2} ${y2}`
}

// Column & Schema Editing Handlers
const openAddColumnModal = () => {
  columnForm.value = {
    column: '',
    name: '',
    new_name: '',
    type: 'VARCHAR',
    length: '255',
    nullable: true,
    default: null,
    auto_increment: false,
    comment: '',
    position: ''
  }
  showAddColumnModal.value = true
}

const openEditColumnModal = (col) => {
  let rawType = col.type || 'VARCHAR'
  let mainType = rawType.split('(')[0].toUpperCase()
  let lenMatch = rawType.match(/\((.+)\)/)
  let lengthStr = lenMatch ? lenMatch[1] : ''

  columnForm.value = {
    column: col.name,
    name: col.name,
    new_name: col.name,
    type: mainType,
    length: lengthStr,
    nullable: col.null,
    default: col.default,
    auto_increment: col.is_auto_increment || false,
    comment: col.comment || '',
    position: ''
  }
  showEditColumnModal.value = true
}

const openAlterTableModal = () => {
  const currentTableObj = tables.value.find(t => t.name === selectedTable.value)
  alterTableForm.value = {
    new_name: selectedTable.value,
    engine: currentTableObj?.engine || 'InnoDB',
    collation: currentTableObj?.collation || 'utf8mb4_unicode_ci'
  }
  showAlterTableModal.value = true
}

const saveAddColumn = async () => {
  if (!columnForm.value.name.trim()) return
  try {
    savingColumn.value = true
    await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/column/add`, columnForm.value)
    showAlert('success', `Column '${columnForm.value.name}' added successfully`)
    showAddColumnModal.value = false
    loadTableSchema()
    loadTableData()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to add column')
  } finally {
    savingColumn.value = false
  }
}

const saveEditColumn = async () => {
  if (!columnForm.value.new_name.trim()) return
  try {
    savingColumn.value = true
    await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/column/update`, columnForm.value)
    showAlert('success', `Column '${columnForm.value.column}' updated successfully`)
    showEditColumnModal.value = false
    loadTableSchema()
    loadTableData()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to update column')
  } finally {
    savingColumn.value = false
  }
}

const saveDropColumn = async (colName) => {
  if (!confirm(`Drop column '${colName}' from table '${selectedTable.value}'? Data in this column will be permanently lost.`)) return
  try {
    await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/column/drop`, {
      column: colName
    })
    showAlert('success', `Column '${colName}' dropped`)
    loadTableSchema()
    loadTableData()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to drop column')
  }
}

const saveAlterTableProps = async () => {
  try {
    savingTableProps.value = true
    const response = await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/alter-props`, alterTableForm.value)
    showAlert('success', response.data.message || 'Table properties updated')
    showAlterTableModal.value = false
    const oldName = selectedTable.value
    await loadTables()
    selectedTable.value = alterTableForm.value.new_name || oldName
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to update table properties')
  } finally {
    savingTableProps.value = false
  }
}

const sortBy = (col) => {
  if (sortCol.value === col) {
    sortDir.value = sortDir.value === 'ASC' ? 'DESC' : 'ASC'
  } else {
    sortCol.value = col
    sortDir.value = 'ASC'
  }
  loadTableData()
}

const isRowSelected = (row) => {
  return selectedRows.value.some(r => JSON.stringify(r) === JSON.stringify(row))
}

const toggleSelectRow = (row) => {
  const idx = selectedRows.value.findIndex(r => JSON.stringify(r) === JSON.stringify(row))
  if (idx > -1) selectedRows.value.splice(idx, 1)
  else selectedRows.value.push(row)
}

const toggleSelectAllRows = () => {
  if (allRowsSelected.value) {
    selectedRows.value = []
  } else {
    selectedRows.value = [...tableRows.value]
  }
  allRowsSelected.value = !allRowsSelected.value
}

// Row Insert / Edit
const openInsertRowModal = () => {
  isEditingRow.value = false
  rowFormData.value = {}
  tableColumns.value.forEach(c => rowFormData.value[c] = '')
  showRowModal.value = true
}

const openEditRowModal = (row) => {
  isEditingRow.value = true
  originalRowData.value = { ...row }
  rowFormData.value = { ...row }
  showRowModal.value = true
}

const saveRowAction = async () => {
  try {
    savingRow.value = true
    if (isEditingRow.value) {
      let whereDict = {}
      if (primaryKeys.value.length > 0) {
        primaryKeys.value.forEach(pk => whereDict[pk] = originalRowData.value[pk])
      } else {
        whereDict = originalRowData.value
      }
      await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/row/update`, {
        where: whereDict,
        data: rowFormData.value
      })
      showAlert('success', 'Row updated successfully')
    } else {
      await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/row/insert`, {
        data: rowFormData.value
      })
      showAlert('success', 'Row inserted successfully')
    }
    showRowModal.value = false
    loadTableData()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Row save failed')
  } finally {
    savingRow.value = false
  }
}

const deleteSingleRow = async (row) => {
  if (!confirm('Are you sure you want to delete this row?')) return
  try {
    const whereDict = {}
    if (primaryKeys.value.length > 0) {
      primaryKeys.value.forEach(pk => whereDict[pk] = row[pk])
    } else {
      whereDict = row
    }
    await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/row/delete`, {
      rows: [whereDict]
    })
    showAlert('success', 'Row deleted')
    loadTableData()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to delete row')
  }
}

const bulkDeleteRows = async () => {
  if (!confirm(`Delete ${selectedRows.value.length} selected row(s)?`)) return
  try {
    const rowsToDelete = selectedRows.value.map(row => {
      if (primaryKeys.value.length > 0) {
        const d = {}
        primaryKeys.value.forEach(pk => d[pk] = row[pk])
        return d
      }
      return row
    })
    await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/row/delete`, {
      rows: rowsToDelete
    })
    showAlert('success', 'Selected rows deleted')
    loadTableData()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Bulk delete failed')
  }
}

// SQL Console & History
const loadSqlHistory = () => {
  const saved = localStorage.getItem(`nimbus_sql_history_${props.database}`)
  if (saved) {
    try { sqlHistory.value = JSON.parse(saved) } catch (e) { sqlHistory.value = [] }
  }
}

const pushSqlHistory = (sql, success) => {
  const timeStr = new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })
  sqlHistory.value.unshift({ sql, success, time: timeStr })
  if (sqlHistory.value.length > 50) sqlHistory.value.pop()
  localStorage.setItem(`nimbus_sql_history_${props.database}`, JSON.stringify(sqlHistory.value))
}

const clearSqlHistory = () => {
  sqlHistory.value = []
  localStorage.removeItem(`nimbus_sql_history_${props.database}`)
}

const runQuery = async () => {
  if (!sqlQuery.value.trim()) return
  const targetSql = extractTargetQuery(sqlTextarea.value, sqlQuery.value)
  if (!targetSql || !targetSql.trim()) return

  try {
    executingSql.value = true
    const response = await axios.post(`/database/manager/${props.database}/query`, {
      sql: targetSql
    })
    sqlResult.value = {
      ...response.data,
      executed_sql: targetSql
    }
    pushSqlHistory(targetSql, response.data.success)
    if (response.data.success) {
      loadTables()
    }
  } catch (err) {
    pushSqlHistory(targetSql, false)
    sqlResult.value = {
      success: false,
      error: err.response?.data?.error || 'SQL query failed',
      executed_sql: targetSql
    }
  } finally {
    executingSql.value = false
  }
}

const getSqlExportTimestamp = () => {
  const now = new Date()
  const pad = (n) => String(n).padStart(2, '0')
  return `${now.getFullYear()}${pad(now.getMonth() + 1)}${pad(now.getDate())}_${pad(now.getHours())}${pad(now.getMinutes())}${pad(now.getSeconds())}`
}

const formatSqlExportCell = (val) => {
  if (val === null || val === undefined) return ''
  if (typeof val === 'object') {
    try { return JSON.stringify(val) } catch { return String(val) }
  }
  return String(val)
}

const exportSqlResultCsv = () => {
  if (!sqlResult.value || sqlResult.value.type !== 'select' || !sqlResult.value.rows?.length) {
    showAlert('warning', 'No SELECT query rows available to export')
    return
  }

  const columns = sqlResult.value.columns || Object.keys(sqlResult.value.rows[0] || {})
  const escapeCsv = (val) => {
    const str = formatSqlExportCell(val)
    if (/[",\r\n]/.test(str)) {
      return `"${str.replace(/"/g, '""')}"`
    }
    return str
  }

  const lines = [
    columns.map(escapeCsv).join(','),
    ...sqlResult.value.rows.map((row) => columns.map((col) => escapeCsv(row[col])).join(','))
  ]

  const blob = new Blob(['\uFEFF' + lines.join('\r\n')], { type: 'text/csv;charset=utf-8;' })
  const url = URL.createObjectURL(blob)
  const link = document.createElement('a')
  link.href = url
  link.download = `${props.database}_query_${getSqlExportTimestamp()}.csv`
  document.body.appendChild(link)
  link.click()
  document.body.removeChild(link)
  URL.revokeObjectURL(url)
  showAlert('success', `Exported ${sqlResult.value.rows.length} rows to CSV`)
}

const exportSqlResultPdf = async () => {
  if (!sqlResult.value || sqlResult.value.type !== 'select' || !sqlResult.value.rows?.length) {
    showAlert('warning', 'No SELECT query rows available to export')
    return
  }

  exportingSqlPdf.value = true
  try {
    const [{ jsPDF }, { default: autoTable }] = await Promise.all([
      import('jspdf'),
      import('jspdf-autotable')
    ])

    const columns = sqlResult.value.columns || Object.keys(sqlResult.value.rows[0] || {})
    const rows = sqlResult.value.rows
    const orientation = columns.length > 5 ? 'landscape' : 'portrait'
    const doc = new jsPDF({ orientation, unit: 'mm', format: 'a4' })

    const pageWidth = doc.internal.pageSize.getWidth()
    const marginX = 10

    doc.setFontSize(13)
    doc.setFont('helvetica', 'bold')
    doc.setTextColor(15, 23, 42)
    doc.text(`SQL Query Export — ${props.database}`, marginX, 13)

    doc.setFontSize(8.5)
    doc.setFont('helvetica', 'normal')
    doc.setTextColor(100, 116, 139)
    const engineLabel = props.engine === 'postgres' ? 'PostgreSQL' : 'MySQL'
    const metaLine = `Engine: ${engineLabel}   |   Rows: ${rows.length}   |   Exported: ${new Date().toLocaleString()}`
    doc.text(metaLine, marginX, 18.5)

    let startY = 23
    const rawSql = (sqlResult.value.executed_sql || sqlQuery.value || '').replace(/\s+/g, ' ').trim()
    if (rawSql) {
      const clippedSql = rawSql.length > 260 ? rawSql.slice(0, 260) + '...' : rawSql
      doc.setFont('courier', 'normal')
      doc.setFontSize(7.5)
      doc.setTextColor(51, 65, 85)
      const sqlLines = doc.splitTextToSize(`SQL: ${clippedSql}`, pageWidth - marginX * 2)
      doc.text(sqlLines, marginX, 23)
      startY = 23 + sqlLines.length * 3.5 + 2
    }

    const body = rows.map((row) =>
      columns.map((col) => (row[col] === null || row[col] === undefined ? 'NULL' : formatSqlExportCell(row[col])))
    )

    autoTable(doc, {
      head: [columns],
      body,
      startY,
      margin: { left: marginX, right: marginX, bottom: 12 },
      styles: {
        fontSize: columns.length > 9 ? 6.5 : (columns.length > 6 ? 7.5 : 8),
        cellPadding: 2,
        overflow: 'linebreak',
        textColor: [30, 41, 59]
      },
      headStyles: {
        fillColor: [16, 185, 129],
        textColor: [255, 255, 255],
        fontStyle: 'bold'
      },
      alternateRowStyles: {
        fillColor: [248, 250, 252]
      },
      didDrawPage: (data) => {
        const pageHeight = doc.internal.pageSize.getHeight()
        doc.setFont('helvetica', 'normal')
        doc.setFontSize(7.5)
        doc.setTextColor(148, 163, 184)
        doc.text(`Nimbus Control Panel  •  Page ${data.pageNumber}`, marginX, pageHeight - 5)
      }
    })

    doc.save(`${props.database}_query_${getSqlExportTimestamp()}.pdf`)
    showAlert('success', `Exported ${rows.length} rows to PDF`)
  } catch (err) {
    console.error('PDF export failed:', err)
    showAlert('danger', 'Failed to export PDF: ' + (err.message || 'Unknown error'))
  } finally {
    exportingSqlPdf.value = false
  }
}

const quickQuery = (q) => {
  sqlQuery.value = q
  activeTab.value = 'sql'
  runQuery()
}

// Create Table DDL
const addColumnToNewTable = () => {
  newTable.value.columns.push({
    name: '', type: 'VARCHAR', length: '255', nullable: true, auto_increment: false, primary_key: false, default: null
  })
}

const createTableAction = async () => {
  if (!newTable.value.name.trim()) return
  try {
    creatingTable.value = true
    await axios.post(`/database/manager/${props.database}/tables/create`, newTable.value)
    showAlert('success', `Table '${newTable.value.name}' created`)
    activeTab.value = 'browse'
    await loadTables()
    selectedTable.value = newTable.value.name
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to create table')
  } finally {
    creatingTable.value = false
  }
}

// Drop / Truncate Table DDL
const confirmTruncateTable = async (tName) => {
  try {
    await axios.post(`/database/manager/${props.database}/tables/${tName}/truncate`)
    showAlert('success', `Table '${tName}' truncated`)
    loadTableData()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to truncate table')
  }
}

const confirmDropTable = async (tName) => {
  try {
    await axios.post(`/database/manager/${props.database}/tables/${tName}/drop`)
    showAlert('success', `Table '${tName}' dropped`)
    selectedTable.value = ''
    loadTables()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to drop table')
  }
}

// Export / Import
const downloadExport = () => {
  const url = `/database/manager/${props.database}/export?format=${exportFormat.value}&table=${exportTable.value}`
  window.location.href = url
}

const exportTableCsv = (tName) => {
  window.location.href = `/database/manager/${props.database}/export?format=csv&table=${tName}`
}

const exportTableSql = (tName) => {
  window.location.href = `/database/manager/${props.database}/export?format=sql&table=${tName}`
}

const uploadImport = async () => {
  if (!importFileInput.value?.files?.length) {
    showAlert('warning', 'Please select a .sql dump file first')
    return
  }
  try {
    importing.value = true
    const formData = new FormData()
    formData.append('file', importFileInput.value.files[0])
    await axios.post(`/database/manager/${props.database}/import`, formData)
    showAlert('success', 'SQL dump imported successfully!')
    loadTables()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Import failed')
  } finally {
    importing.value = false
  }
}

// EXPLAIN Query Plan
const explainQuery = async () => {
  if (!sqlQuery.value.trim()) return
  const targetSql = extractTargetQuery(sqlTextarea.value, sqlQuery.value)
  if (!targetSql || !targetSql.trim()) return

  try {
    explainingSql.value = true
    explainResult.value = null
    const response = await axios.post(`/database/manager/${props.database}/query/explain`, {
      sql: targetSql
    })
    explainResult.value = response.data
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to explain query plan')
  } finally {
    explainingSql.value = false
  }
}

// Table Operations (Optimize, Repair, Check, Analyze, Copy, Auto-Increment)
const runTableOperation = async (op) => {
  if (!selectedTable.value) return
  try {
    operatingTable.value = true
    const response = await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/${op}`)
    operationResult.value = response.data
    showAlert('success', `Operation '${op.toUpperCase()}' completed on ${selectedTable.value}`)
    await loadTables()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || `Failed to run ${op} on table`)
  } finally {
    operatingTable.value = false
  }
}

const copyTableAction = async () => {
  const target = (copyTableForm.value.new_name || copyTableForm.value.target_name || '').trim()
  if (!selectedTable.value || !target) return
  try {
    copyingTable.value = true
    const response = await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/copy`, {
      new_name: target,
      new_table_name: target,
      target_name: target,
      mode: copyTableForm.value.mode || 'structure_and_data'
    })
    showAlert('success', response.data.message || 'Table copied successfully')
    await loadTables()
    selectedTable.value = target
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to copy table')
  } finally {
    copyingTable.value = false
  }
}

const saveAutoIncrement = async () => {
  if (!selectedTable.value || !autoIncForm.value.value) return
  try {
    savingAutoInc.value = true
    const response = await axios.post(`/database/manager/${props.database}/tables/${selectedTable.value}/auto-increment`, {
      value: autoIncForm.value.value,
      auto_increment: autoIncForm.value.value
    })
    showAlert('success', response.data.message || 'AUTO_INCREMENT value updated')
    await loadTables()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to update AUTO_INCREMENT')
  } finally {
    savingAutoInc.value = false
  }
}

// Custom Multi-Table Exporter
const downloadCustomExport = () => {
  if (!customExport.value.tables.length) {
    showAlert('warning', 'Please select at least one table to export')
    return
  }

  const form = document.createElement('form')
  form.method = 'POST'
  form.action = `/database/manager/${props.database}/export/custom`
  form.style.display = 'none'

  const csrfMeta = document.querySelector('meta[name="csrf-token"]')
  if (csrfMeta) {
    const csrfInput = document.createElement('input')
    csrfInput.type = 'hidden'
    csrfInput.name = '_token'
    csrfInput.value = csrfMeta.getAttribute('content')
    form.appendChild(csrfInput)
  }

  customExport.value.tables.forEach(tbl => {
    const tblInput = document.createElement('input')
    tblInput.type = 'hidden'
    tblInput.name = 'tables[]'
    tblInput.value = tbl
    form.appendChild(tblInput)
  })

  const fmtInput = document.createElement('input')
  fmtInput.type = 'hidden'
  fmtInput.name = 'format'
  fmtInput.value = customExport.value.format
  form.appendChild(fmtInput)

  const modeInput = document.createElement('input')
  modeInput.type = 'hidden'
  modeInput.name = 'mode'
  modeInput.value = customExport.value.mode
  form.appendChild(modeInput)

  if (customExport.value.drop_tables) {
    const dropInput = document.createElement('input')
    dropInput.type = 'hidden'
    dropInput.name = 'drop_tables'
    dropInput.value = '1'
    form.appendChild(dropInput)
  }

  document.body.appendChild(form)
  form.submit()
  document.body.removeChild(form)
}

// Global Search & Replace Across Database
const runGlobalSearch = async () => {
  if (!globalSearchTerm.value.trim()) return
  try {
    searchingGlobal.value = true
    globalSearchResults.value = null
    const response = await axios.post(`/database/manager/${props.database}/search`, {
      term: globalSearchTerm.value.trim(),
      tables: selectedSearchTables.value
    })
    globalSearchResults.value = response.data
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Global search failed')
  } finally {
    searchingGlobal.value = false
  }
}

const runGlobalReplace = async () => {
  if (!globalReplaceSearchTerm.value.trim() || selectedReplaceTables.value.length === 0) return
  if (!confirm(`Are you sure you want to replace "${globalReplaceSearchTerm.value}" with "${globalReplaceTerm.value}" across ${selectedReplaceTables.value.length} selected tables? This will update data directly.`)) {
    return
  }

  try {
    replacingGlobal.value = true
    globalReplaceResult.value = null
    const response = await axios.post(`/database/manager/${props.database}/replace`, {
      search: globalReplaceSearchTerm.value,
      replace: globalReplaceTerm.value,
      tables: selectedReplaceTables.value
    })
    globalReplaceResult.value = response.data
    showAlert('success', response.data.message || 'Global replace completed')
    loadTableData()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Global replace failed')
  } finally {
    replacingGlobal.value = false
  }
}

// Processlist & Active Queries
const loadProcesslist = async () => {
  try {
    loadingProcesslist.value = true
    const response = await axios.get(`/database/manager/${props.database}/processlist`)
    processlist.value = response.data.processes || response.data.processlist || []
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to load processlist')
  } finally {
    loadingProcesslist.value = false
  }
}

const killQueryProcess = async (processId) => {
  if (!confirm(`Terminate MySQL process #${processId}?`)) return
  try {
    killingProcessId.value = processId
    const response = await axios.post(`/database/manager/${props.database}/processlist/kill`, {
      process_id: processId
    })
    showAlert('success', response.data.message || `Process #${processId} killed`)
    loadProcesslist()
  } catch (err) {
    showAlert('danger', err.response?.data?.error || 'Failed to kill process')
  } finally {
    killingProcessId.value = null
  }
}
</script>

<style scoped>
.table-list-item {
  border: none;
  background: transparent;
  transition: all 0.2s ease;
}

.table-list-item:hover {
  background: rgba(94, 114, 228, 0.08);
}

.table-list-item.active {
  background: #ffffff;
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.08);
}

.action-btn-sm {
  width: 28px;
  height: 28px;
  border-radius: 50%;
  border: none;
  background: transparent;
  display: flex;
  align-items: center;
  justify-content: center;
  transition: all 0.2s ease;
}

.action-btn-sm:hover {
  background: #f8f9fa;
  transform: scale(1.1);
}

.spin-animation {
  animation: rotate 1.5s linear infinite;
}

@keyframes rotate {
  from { transform: rotate(0deg); }
  to { transform: rotate(360deg); }
}

.dropdown-toggle-custom::after,
.dropdown-toggle::after {
  display: none !important;
  content: none !important;
}

.designer-rel-line {
  transition: all 0.2s ease;
}

.designer-rel-line:hover {
  stroke-width: 3;
  stroke: #2dce89;
}

.cursor-grab {
  cursor: grab;
}

.cursor-grab:active {
  cursor: grabbing;
}

.fade-enter-active, .fade-leave-active { transition: opacity 0.2s ease; }
.fade-enter-from, .fade-leave-to { opacity: 0; }

.history-item {
  transition: all 0.2s ease;
}
.history-item:hover {
  background: #ffffff !important;
  border-color: #5e72e4 !important;
}
</style>
