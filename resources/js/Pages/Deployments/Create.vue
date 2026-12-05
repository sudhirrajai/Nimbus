<template>
  <MainLayout>
    <Head title="New Deployment" />
    <div class="container-fluid py-4">

      <div class="row mb-4">
        <div class="col-12">
          <div class="d-flex align-items-center">
            <button class="btn btn-link text-dark p-0 me-3 mb-0" @click="goBack">
              <i class="material-symbols-rounded">arrow_back</i>
            </button>
            <div>
              <h4 class="font-weight-bolder mb-0">New Deployment</h4>
              <p class="mb-0 text-sm">Configure a Git-based deployment for your domain</p>
            </div>
          </div>
        </div>
      </div>

      <!-- Alert Messages -->
      <div class="row" v-if="alert.show">
        <div class="col-12">
          <div :class="`alert alert-${alert.type} alert-dismissible fade show`" role="alert">
            <span class="alert-icon"><i class="material-symbols-rounded">{{ alert.type === 'success' ? 'check_circle' : 'error' }}</i></span>
            <span class="alert-text"><strong>{{ alert.type === 'success' ? 'Success!' : 'Error!' }}</strong> {{ alert.message }}</span>
            <button type="button" class="btn-close" @click="alert.show = false"></button>
          </div>
        </div>
      </div>

      <!-- Step Progress -->
      <div class="row mb-4">
        <div class="col-12">
          <div class="card">
            <div class="card-body py-3">
              <div class="d-flex justify-content-between align-items-center">
                <div v-for="(s, index) in steps" :key="index"
                  class="step-item d-flex align-items-center"
                  :class="{ 'flex-grow-1': index < steps.length - 1 }"
                >
                  <div class="d-flex align-items-center">
                    <div class="step-circle"
                      :class="{
                        'active': currentStep === index,
                        'completed': currentStep > index,
                        'pending': currentStep < index
                      }"
                    >
                      <i v-if="currentStep > index" class="material-symbols-rounded text-sm">check</i>
                      <span v-else>{{ index + 1 }}</span>
                    </div>
                    <span class="step-label ms-2 d-none d-md-inline text-sm"
                      :class="{ 'font-weight-bold': currentStep === index }"
                    >{{ s.label }}</span>
                  </div>
                  <div v-if="index < steps.length - 1" class="step-line flex-grow-1 mx-3"
                    :class="{ 'completed': currentStep > index }"
                  ></div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- Step Content -->
      <div class="row">
        <div class="col-12 col-lg-7">
          <div class="card">
            <div class="card-body p-4">

              <!-- Step 1: Select Domain -->
              <div v-if="currentStep === 0">
                <h5 class="font-weight-bolder mb-1">Select Domain</h5>
                <p class="text-sm text-secondary mb-4">Choose the domain you want to deploy to</p>

                <div v-if="loadingDomains" class="text-center py-4">
                  <div class="spinner-border text-dark" role="status">
                    <span class="visually-hidden">Loading...</span>
                  </div>
                </div>

                <div v-else-if="availableDomains.length === 0" class="text-center py-4">
                  <i class="material-symbols-rounded text-secondary" style="font-size: 48px;">language</i>
                  <p class="text-secondary mt-2">No domains available. Please add a domain first.</p>
                  <button class="btn btn-sm bg-gradient-dark" @click="router.visit('/domains')">
                    Go to Domains
                  </button>
                </div>

                <div v-else>
                  <!-- Search input -->
                  <div class="mb-3 d-flex align-items-center">
                    <ExpandableSearch v-model="searchQuery" placeholder="Search domains..." />
                  </div>

                  <!-- No Search Results Empty State -->
                  <div v-if="filteredDomains.length === 0" class="text-center py-4">
                    <i class="material-symbols-rounded text-secondary" style="font-size: 48px;">search_off</i>
                    <p class="text-secondary mt-2">No domains match your search "{{ searchQuery }}".</p>
                  </div>

                  <!-- Domains List -->
                  <div v-else class="list-group mb-3">
                    <label v-for="domain in paginatedDomains" :key="domain.name"
                      class="list-group-item list-group-item-action d-flex justify-content-between align-items-center border-0 border-bottom"
                      :class="{
                        'active-domain': form.domain === domain.name,
                        'opacity-50': domain.has_deployment
                      }"
                      style="cursor: pointer;"
                    >
                      <div class="d-flex align-items-center">
                        <input type="radio" :value="domain.name" v-model="form.domain"
                          :disabled="domain.has_deployment"
                          class="form-check-input me-3"
                        >
                        <div>
                          <span class="font-weight-bold">{{ domain.name }}</span>
                          <br>
                          <small class="text-secondary">/var/www/{{ domain.name }}</small>
                        </div>
                      </div>
                      <span v-if="domain.has_deployment" class="badge bg-gradient-warning">
                        Has deployment
                      </span>
                    </label>
                  </div>

                  <!-- Pagination -->
                  <div v-if="filteredDomains.length > itemsPerPage" class="d-flex justify-content-between align-items-center mt-3">
                    <div class="text-xs text-secondary">
                      Showing {{ paginationStart + 1 }} to {{ Math.min(paginationEnd, filteredDomains.length) }} of {{ filteredDomains.length }} entries
                    </div>
                    <ul class="pagination pagination-sm mb-0">
                      <li class="page-item" :class="{ disabled: currentPage === 1 }">
                        <button class="page-link" @click="currentPage--" aria-label="Previous">
                          <i class="material-symbols-rounded text-xs">chevron_left</i>
                        </button>
                      </li>
                      <li v-for="page in totalPages" :key="page" class="page-item" :class="{ active: currentPage === page }">
                        <button class="page-link" @click="currentPage = page">{{ page }}</button>
                      </li>
                      <li class="page-item" :class="{ disabled: currentPage === totalPages }">
                        <button class="page-link" @click="currentPage++" aria-label="Next">
                          <i class="material-symbols-rounded text-xs">chevron_right</i>
                        </button>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>

              <!-- Step 2: Repository Type -->
              <div v-if="currentStep === 1">
                <h5 class="font-weight-bolder mb-1">Repository Type</h5>
                <p class="text-sm text-secondary mb-4">Is your repository public or private?</p>

                <div class="row g-3">
                  <div class="col-6">
                    <div class="card h-100 cursor-pointer repo-type-card"
                      :class="{ 'is-selected border-dark border-2': form.repo_type === 'public' }"
                      @click="form.repo_type = 'public'"
                    >
                      <span v-if="form.repo_type === 'public'" class="repo-type-check" aria-hidden="true">
                        <i class="material-symbols-rounded">check_circle</i>
                      </span>
                      <div class="card-body text-center py-4">
                        <i class="material-symbols-rounded mb-2 repo-type-icon" style="font-size: 48px;">public</i>
                        <h6 class="mb-1">Public</h6>
                        <p class="text-sm text-secondary mb-0">Anyone can see this repository</p>
                      </div>
                    </div>
                  </div>
                  <div class="col-6">
                    <div class="card h-100 cursor-pointer repo-type-card"
                      :class="{ 'is-selected border-dark border-2': form.repo_type === 'private' }"
                      @click="form.repo_type = 'private'"
                    >
                      <span v-if="form.repo_type === 'private'" class="repo-type-check" aria-hidden="true">
                        <i class="material-symbols-rounded">check_circle</i>
                      </span>
                      <div class="card-body text-center py-4">
                        <i class="material-symbols-rounded mb-2 repo-type-icon" style="font-size: 48px;">lock</i>
                        <h6 class="mb-1">Private</h6>
                        <p class="text-sm text-secondary mb-0">Requires authentication token</p>
                      </div>
                    </div>
                  </div>
                </div>

                <!-- Removed Token input from here, moved to Step 3 -->
              </div>

              <!-- Step 3: Repository URL -->
              <div v-if="currentStep === 2">
                <h5 class="font-weight-bolder mb-1">Repository Details</h5>
                <p class="text-sm text-secondary mb-4">Provide the URL and authentication for your repository</p>

                <!-- URL Type Toggle -->
                <div class="d-flex gap-2 mb-3">
                  <button class="btn btn-sm mb-0" :class="form.url_type === 'https' ? 'bg-gradient-dark' : 'btn-outline-dark'"
                    @click="form.url_type = 'https'">
                    HTTPS
                  </button>
                  <button class="btn btn-sm mb-0" :class="form.url_type === 'ssh' ? 'bg-gradient-dark' : 'btn-outline-dark'"
                    @click="form.url_type = 'ssh'">
                    SSH
                  </button>
                </div>

                <!-- Token input for private HTTPS repos -->
                <div v-if="form.repo_type === 'private' && form.url_type === 'https'" class="form-group mb-4">
                  <div class="d-flex justify-content-between align-items-center mb-2">
                    <label class="form-control-label font-weight-bold mb-0">
                      <i class="material-symbols-rounded text-sm me-1 align-middle">key</i>
                      Personal Access Token / App Password
                    </label>
                    <span v-if="savedTokens.length > 0" class="badge bg-light text-dark text-xxs font-weight-normal border">
                      {{ savedTokens.length }} saved {{ savedTokens.length === 1 ? 'credential' : 'credentials' }} available
                    </span>
                  </div>

                  <!-- Quick Select Saved Token (Vault) -->
                  <div v-if="savedTokens.length > 0" class="mb-3 p-3 bg-gray-100 border-radius-lg border">
                    <div class="d-flex justify-content-between align-items-center mb-2">
                      <span class="text-xs font-weight-bold text-dark d-flex align-items-center">
                        <i class="material-symbols-rounded text-sm text-success me-1">lock_reset</i>
                        Reuse Saved Git Credential
                      </span>
                      <button
                        v-if="selectedTokenMode === 'saved'"
                        type="button"
                        class="btn btn-link text-xs text-primary p-0 mb-0"
                        @click="switchToManualToken"
                      >
                        + Enter New / Different Token
                      </button>
                      <button
                        v-else
                        type="button"
                        class="btn btn-link text-xs text-success p-0 mb-0 font-weight-bold"
                        @click="selectedTokenMode = 'saved'"
                      >
                        Select from Saved Tokens
                      </button>
                    </div>

                    <div v-if="selectedTokenMode === 'saved'">
                      <select
                        class="form-select text-xs font-monospace bg-white border"
                        v-model="selectedSavedTokenId"
                        @change="onSelectSavedToken"
                      >
                        <option value="" disabled>-- Select a saved token to reuse --</option>
                        <option v-for="t in savedTokens" :key="t.id" :value="t.id">
                          [{{ t.provider }}] {{ t.masked_token }} — used in {{ t.domain }}{{ t.used_in.length > 1 ? ` (+${t.used_in.length - 1} more)` : '' }}
                        </option>
                      </select>
                      <small class="text-secondary d-block mt-1 text-xxs">
                        <i class="material-symbols-rounded text-xxs me-1 align-middle text-success">check_circle</i>
                        Selecting a saved token reuses credentials securely without having to generate a new token in GitHub/GitLab.
                      </small>
                    </div>
                  </div>

                  <!-- Manual Token Input -->
                  <div v-if="selectedTokenMode === 'manual' || savedTokens.length === 0">
                    <div class="input-group input-group-outline">
                      <input
                        :type="showToken ? 'text' : 'password'"
                        v-model="form.access_token"
                        class="form-control"
                        placeholder="ghp_xxxx or glpat-xxxx or app password"
                      >
                      <button class="btn btn-outline-dark mb-0" @click="showToken = !showToken" type="button">
                        <i class="material-symbols-rounded text-sm">{{ showToken ? 'visibility_off' : 'visibility' }}</i>
                      </button>
                    </div>
                    <small class="text-muted d-block mt-1">
                      Required for private HTTPS repositories. 
                      GitHub: <a href="https://github.com/settings/tokens" target="_blank" class="text-dark font-weight-bold">Personal Access Token</a> (needs <code>repo</code> scope) &bull; 
                      GitLab: Token with <code>read_repository</code> &bull; 
                      Bitbucket: App password with repository read permission.
                    </small>
                  </div>
                </div>

                <!-- SSH Key Display for SSH repos -->
                <div v-if="form.url_type === 'ssh'" class="alert alert-light border mb-4">
                   <div class="d-flex justify-content-between align-items-center mb-1">
                     <h6 class="text-sm mb-0"><i class="material-symbols-rounded text-sm me-1 align-middle">key</i>Server SSH Key</h6>
                     <span v-if="copiedSshKey" class="badge bg-gradient-success">Copied!</span>
                   </div>
                   <p class="text-xs text-secondary mb-2">Add this public key to your repository's Deploy Keys or your Git provider account to allow Nimbus to clone it.</p>
                   
                   <div v-if="loadingSshKey" class="text-center py-3">
                     <span class="spinner-border spinner-border-sm text-dark" role="status"></span>
                   </div>
                   <div v-else-if="sshKeyError" class="text-danger text-xs py-2">
                     <i class="material-symbols-rounded text-xs me-1">error</i> {{ sshKeyError }}
                   </div>
                   <div v-else class="position-relative">
                     <textarea readonly class="form-control text-xs bg-gray-100 p-2 border-radius-sm font-monospace" rows="4" style="resize: none;" :value="sshKey" @click="$event.target.select()"></textarea>
                     <button class="btn btn-sm btn-dark position-absolute bottom-0 end-0 m-2 px-2 py-1 mb-2" @click="copySshKey">
                       <i class="material-symbols-rounded text-sm">{{ copiedSshKey ? 'check' : 'content_copy' }}</i>
                     </button>
                   </div>
                </div>

                <div class="form-group">
                  <label class="form-control-label">Repository URL</label>
                  <div class="input-group input-group-outline">
                    <input
                      type="text"
                      v-model="form.repo_url"
                      class="form-control"
                      :placeholder="form.url_type === 'https' ? 'https://github.com/user/repo.git' : 'git@github.com:user/repo.git'"
                    >
                    <button class="btn btn-outline-dark mb-0" @click="validateRepository" :disabled="validatingRepo || !form.repo_url.trim()" type="button">
                      <span v-if="validatingRepo" class="spinner-border spinner-border-sm me-1" role="status"></span>
                      <i v-else class="material-symbols-rounded text-sm me-1">verified</i>
                      Validate
                    </button>
                  </div>
                  <!-- Validation result -->
                  <div v-if="repoValidation" class="mt-2">
                    <small :class="repoValidation.valid ? 'text-success' : 'text-danger'">
                      <i class="material-symbols-rounded text-sm me-1">{{ repoValidation.valid ? 'check_circle' : 'error' }}</i>
                      {{ repoValidation.message }}
                    </small>
                  </div>
                </div>
              </div>

              <!-- Step 4: Branch Selection -->
              <div v-if="currentStep === 3">
                <h5 class="font-weight-bolder mb-1">Select Branch</h5>
                <p class="text-sm text-secondary mb-4">Choose the branch to deploy from</p>

                <div class="d-flex justify-content-end mb-3">
                  <button class="btn btn-sm btn-outline-dark mb-0" @click="fetchBranches" :disabled="fetchingBranches">
                    <span v-if="fetchingBranches" class="spinner-border spinner-border-sm me-1" role="status"></span>
                    <i v-else class="material-symbols-rounded text-sm me-1">refresh</i>
                    Fetch Branches
                  </button>
                </div>

                <!-- Fetched branches -->
                <div v-if="branches.length > 0" class="mb-3">
                  <label class="form-control-label mb-2">Available Branches</label>
                  <div class="list-group">
                    <label v-for="branch in branches" :key="branch"
                      class="list-group-item list-group-item-action d-flex align-items-center border-0 border-bottom"
                      :class="{ 'active-domain': form.branch === branch }"
                      style="cursor: pointer;"
                    >
                      <input type="radio" :value="branch" v-model="form.branch" class="form-check-input me-3">
                      <div>
                        <i class="material-symbols-rounded text-sm me-1 opacity-5">fork_right</i>
                        <span>{{ branch }}</span>
                        <span v-if="branch === 'main' || branch === 'master'" class="badge badge-sm bg-gradient-dark ms-2">default</span>
                      </div>
                    </label>
                  </div>
                </div>

                <!-- Manual branch input -->
                <div class="form-group mt-3">
                  <label class="form-control-label">Or type branch name manually</label>
                  <div class="input-group input-group-outline">
                    <input
                      type="text"
                      v-model="form.branch"
                      class="form-control"
                      placeholder="main"
                    >
                  </div>
                </div>
              </div>

              <!-- Step 5: Review & Deploy -->
              <div v-if="currentStep === 4">
                <h5 class="font-weight-bolder mb-1">Review & Create</h5>
                <p class="text-sm text-secondary mb-4">Confirm your deployment configuration</p>

                <div class="card bg-gray-100">
                  <div class="card-body">
                    <div class="row">
                      <div class="col-md-6 mb-3">
                        <label class="text-xs text-uppercase text-secondary font-weight-bolder">Domain</label>
                        <p class="mb-0 font-weight-bold">{{ form.domain }}</p>
                      </div>
                      <div class="col-md-6 mb-3">
                        <label class="text-xs text-uppercase text-secondary font-weight-bolder">Repository Type</label>
                        <p class="mb-0">
                          <i class="material-symbols-rounded text-sm me-1">{{ form.repo_type === 'private' ? 'lock' : 'public' }}</i>
                          {{ form.repo_type }}
                        </p>
                      </div>
                      <div class="col-md-6 mb-3">
                        <label class="text-xs text-uppercase text-secondary font-weight-bolder">URL Type</label>
                        <p class="mb-0">{{ form.url_type.toUpperCase() }}</p>
                      </div>
                      <div class="col-md-6 mb-3">
                        <label class="text-xs text-uppercase text-secondary font-weight-bolder">Branch</label>
                        <p class="mb-0">
                          <span class="badge bg-gradient-dark">{{ form.branch }}</span>
                        </p>
                      </div>
                      <div class="col-12 mb-3">
                        <label class="text-xs text-uppercase text-secondary font-weight-bolder">Repository URL</label>
                        <p class="mb-0 text-sm" style="word-break: break-all;">{{ form.repo_url }}</p>
                      </div>
                      <div class="col-12" v-if="form.repo_type === 'private'">
                        <label class="text-xs text-uppercase text-secondary font-weight-bolder">Access Token</label>
                        <p class="mb-0 text-sm">•••••••••••••••••••</p>
                      </div>
                    </div>
                  </div>
                </div>

                <div class="alert alert-info mt-3 mb-0 py-2" role="alert">
                  <small>
                    <i class="material-symbols-rounded text-sm me-1">info</i>
                    This will create the deployment configuration. You can then trigger the deployment from the dashboard.
                    If your repository contains a <code>nimbus.yaml</code> file, it will be used for automated setup.
                  </small>
                </div>
              </div>

            </div>

            <!-- Navigation buttons -->
            <div class="card-footer d-flex justify-content-between">
              <button v-if="currentStep > 0" class="btn btn-outline-secondary mb-0" @click="prevStep">
                <i class="material-symbols-rounded text-sm me-1">arrow_back</i>
                Back
              </button>
              <div v-else></div>

              <button v-if="currentStep < steps.length - 1" class="btn bg-gradient-dark mb-0"
                @click="nextStep" :disabled="!canProceed">
                Next
                <i class="material-symbols-rounded text-sm ms-1">arrow_forward</i>
              </button>
              <button v-else class="btn bg-gradient-dark mb-0"
                @click="createDeployment" :disabled="submitting || !canProceed">
                <span v-if="submitting" class="spinner-border spinner-border-sm me-2" role="status"></span>
                <i v-else class="material-symbols-rounded text-sm me-1">rocket_launch</i>
                Create Deployment
              </button>
            </div>
          </div>
        </div>

        <!-- Help & Documentation Sidebar -->
        <div class="col-12 col-lg-5">
          <div class="card h-100">
            <div class="card-header pb-0 p-4">
              <div class="row">
                <div class="col-md-8 d-flex align-items-center">
                  <h6 class="mb-0 text-dark font-weight-bold">Deployment Automation</h6>
                </div>
              </div>
            </div>
            <div class="card-body p-4">
              <p class="text-sm">
                Nimbus uses an optional <code>nimbus.yaml</code> file in your repository root to automate the deployment process.
              </p>

              <div class="timeline timeline-one-side">
                <div class="timeline-block mb-3">
                  <span class="timeline-step">
                    <i class="material-symbols-rounded text-info text-gradient">download_for_offline</i>
                  </span>
                  <div class="timeline-content">
                    <h6 class="text-dark text-sm font-weight-bold mb-0">1. Clone & Validation</h6>
                    <p class="text-secondary font-weight-bold text-xs mt-1 mb-0">The repository is cloned and runtimes (PHP, Node, etc.) are verified.</p>
                  </div>
                </div>
                <div class="timeline-block mb-3">
                  <span class="timeline-step">
                    <i class="material-symbols-rounded text-success text-gradient">build</i>
                  </span>
                  <div class="timeline-content">
                    <h6 class="text-dark text-sm font-weight-bold mb-0">2. Install & Build</h6>
                    <p class="text-secondary font-weight-bold text-xs mt-1 mb-0">Your <code>install</code> and <code>build</code> commands are executed in sequence.</p>
                  </div>
                </div>
                <div class="timeline-block mb-3">
                  <span class="timeline-step">
                    <i class="material-symbols-rounded text-warning text-gradient">settings_suggest</i>
                  </span>
                  <div class="timeline-content">
                    <h6 class="text-dark text-sm font-weight-bold mb-0">3. Environment & Nginx</h6>
                    <p class="text-secondary font-weight-bold text-xs mt-1 mb-0">Environment variables are injected into <code>.env</code> and Nginx is auto-configured.</p>
                  </div>
                </div>
              </div>

              <div class="bg-gray-100 border-radius-lg p-3 mt-4">
                <h6 class="text-sm mb-2 text-dark font-weight-bold">Need a template?</h6>
                <p class="text-xs text-secondary">Download our recommended <code>nimbus.yaml</code> specification supporting PHP, Node.js, PM2, Python, and reverse proxies.</p>
                <div class="d-flex gap-2 mt-2">
                  <button @click="downloadExampleYaml('universal')" class="btn btn-sm bg-gradient-dark mb-0 flex-grow-1">
                    <i class="material-symbols-rounded text-sm me-1">download</i>
                    Download nimbus.yaml
                  </button>
                  <button @click="openYamlModal" class="btn btn-sm btn-outline-dark mb-0">
                    <i class="material-symbols-rounded text-sm me-1">preview</i>
                    Stack Presets
                  </button>
                </div>
              </div>

              <div class="mt-4">
                <h6 class="text-sm mb-2 text-dark font-weight-bold">Security Note</h6>
                <p class="text-xs text-secondary">
                  Commands are scanned against a security blacklist. Avoid using chained commands (<code>&&</code>, <code>||</code>) on a single line; use separate list items instead.
                </p>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- nimbus.yaml Presets Modal -->
      <div class="modal-backdrop fade show" v-if="showYamlModal" @click="showYamlModal = false"></div>
      <div class="modal fade show d-block" v-if="showYamlModal">
        <div class="modal-dialog modal-dialog-centered modal-lg">
          <div class="modal-content border-0 shadow-2xl">
            <div class="modal-header border-0 pb-0">
              <div class="d-flex align-items-center gap-2">
                <div class="icon-shape icon-sm bg-gradient-dark text-white rounded-circle shadow text-center d-flex align-items-center justify-content-center" style="width:34px;height:34px;">
                  <i class="material-symbols-rounded text-sm">integration_instructions</i>
                </div>
                <div>
                  <h5 class="modal-title font-weight-bolder text-dark mb-0">nimbus.yaml Specification & Presets</h5>
                  <p class="text-xs text-secondary mb-0">Commit <code>nimbus.yaml</code> to your repository root for automated deployment</p>
                </div>
              </div>
              <button type="button" class="btn-close" @click="showYamlModal = false"></button>
            </div>
            <div class="modal-body py-3">
              <!-- Stack Presets Tabs -->
              <div class="nav-wrapper position-relative end-0 mb-3">
                <ul class="nav nav-pills nav-fill p-1 bg-light rounded" role="tablist">
                  <li class="nav-item">
                    <a class="nav-link mb-0 px-3 py-1 text-xs font-weight-bold" :class="{ 'active bg-white text-dark shadow-sm': selectedPreset === 'universal' }" @click="selectedPreset = 'universal'" href="javascript:;">
                      Universal Reference
                    </a>
                  </li>
                  <li class="nav-item">
                    <a class="nav-link mb-0 px-3 py-1 text-xs font-weight-bold" :class="{ 'active bg-white text-dark shadow-sm': selectedPreset === 'nodejs' }" @click="selectedPreset = 'nodejs'" href="javascript:;">
                      Node.js / PM2 / Next.js
                    </a>
                  </li>
                  <li class="nav-item">
                    <a class="nav-link mb-0 px-3 py-1 text-xs font-weight-bold" :class="{ 'active bg-white text-dark shadow-sm': selectedPreset === 'laravel' }" @click="selectedPreset = 'laravel'" href="javascript:;">
                      Laravel / PHP
                    </a>
                  </li>
                  <li class="nav-item">
                    <a class="nav-link mb-0 px-3 py-1 text-xs font-weight-bold" :class="{ 'active bg-white text-dark shadow-sm': selectedPreset === 'python' }" @click="selectedPreset = 'python'" href="javascript:;">
                      Python
                    </a>
                  </li>
                </ul>
              </div>

              <!-- YAML Code Viewer -->
              <div class="position-relative">
                <pre class="bg-dark text-light p-3 rounded font-monospace text-xs mb-0" style="max-height: 420px; overflow-y: auto; line-height: 1.5;"><code>{{ yamlPresets[selectedPreset] }}</code></pre>
                <button 
                  class="btn btn-sm btn-white position-absolute top-0 end-0 m-2 shadow-sm text-xs" 
                  @click="copyYamlContent"
                >
                  <i class="material-symbols-rounded text-xs me-1">{{ copiedYaml ? 'check' : 'content_copy' }}</i>
                  {{ copiedYaml ? 'Copied!' : 'Copy' }}
                </button>
              </div>
            </div>
            <div class="modal-footer border-0 pt-0">
              <button class="btn btn-outline-secondary btn-sm mb-0" @click="showYamlModal = false">
                Close
              </button>
              <button class="btn bg-gradient-dark btn-sm mb-0 text-white" @click="downloadExampleYaml(selectedPreset)">
                <i class="material-symbols-rounded text-sm me-1">download</i>
                Download This nimbus.yaml
              </button>
            </div>
          </div>
        </div>
      </div>

    </div>
  </MainLayout>
</template>


<script setup>
import MainLayout from '@/Layouts/MainLayout.vue'
import { ref, computed, onMounted } from 'vue'
import axios from 'axios'
import { Head, router } from '@inertiajs/vue3'

const currentStep = ref(0)
const submitting = ref(false)
const loadingDomains = ref(false)
const validatingRepo = ref(false)
const fetchingBranches = ref(false)
const showToken = ref(false)

const availableDomains = ref([])
const searchQuery = ref('')
const currentPage = ref(1)
const itemsPerPage = ref(10)

const filteredDomains = computed(() => {
  if (!searchQuery.value) return availableDomains.value
  const q = searchQuery.value.toLowerCase()
  return availableDomains.value.filter(domain => domain.name.toLowerCase().includes(q))
})

const totalPages = computed(() => Math.ceil(filteredDomains.value.length / itemsPerPage.value))
const paginationStart = computed(() => (currentPage.value - 1) * itemsPerPage.value)
const paginationEnd = computed(() => currentPage.value * itemsPerPage.value)

const paginatedDomains = computed(() => {
  return filteredDomains.value.slice(paginationStart.value, paginationEnd.value)
})

const branches = ref([])
const repoValidation = ref(null)

const sshKey = ref('')
const loadingSshKey = ref(false)
const sshKeyError = ref('')
const copiedSshKey = ref(false)

const steps = [
  { label: 'Domain' },
  { label: 'Repo Type' },
  { label: 'Repo URL' },
  { label: 'Branch' },
  { label: 'Review' },
]

const form = ref({
  domain: '',
  repo_type: 'public',
  url_type: 'https',
  repo_url: '',
  access_token: '',
  branch: 'main',
})

const savedTokens = ref([])
const selectedSavedTokenId = ref('')
const selectedTokenMode = ref('saved') // 'saved' or 'manual'

const alert = ref({
  show: false,
  type: 'success',
  message: ''
})

onMounted(() => {
  loadDomains()
  loadSavedTokens()
})

const showAlert = (type, message) => {
  alert.value = { show: true, type, message }
  setTimeout(() => { alert.value.show = false }, 5000)
}

const canProceed = computed(() => {
  switch (currentStep.value) {
    case 0: return !!form.value.domain
    case 1: return true
    case 2:
      if (form.value.repo_type === 'private' && form.value.url_type === 'https') {
        if (!form.value.access_token.trim()) return false
      }
      return !!form.value.repo_url.trim()
    case 3: return !!form.value.branch.trim()
    case 4: return true
    default: return false
  }
})

const loadDomains = async () => {
  try {
    loadingDomains.value = true
    const res = await axios.get('/deployments/domains')
    availableDomains.value = res.data
  } catch (error) {
    showAlert('danger', 'Failed to load domains')
  } finally {
    loadingDomains.value = false
  }
}

const loadSavedTokens = async () => {
  try {
    const res = await axios.get('/deployments/saved-tokens')
    if (res.data.success && res.data.tokens?.length > 0) {
      savedTokens.value = res.data.tokens
      // Pre-select first token if currently empty
      if (!form.value.access_token && savedTokens.value.length > 0) {
        selectedSavedTokenId.value = savedTokens.value[0].id
        form.value.access_token = savedTokens.value[0].token
      }
    } else {
      savedTokens.value = []
      selectedTokenMode.value = 'manual'
    }
  } catch (error) {
    console.warn('Could not load saved tokens:', error)
    selectedTokenMode.value = 'manual'
  }
}

const onSelectSavedToken = () => {
  const chosen = savedTokens.value.find(t => t.id === selectedSavedTokenId.value)
  if (chosen) {
    form.value.access_token = chosen.token
  }
}

const switchToManualToken = () => {
  selectedTokenMode.value = 'manual'
  selectedSavedTokenId.value = ''
  form.value.access_token = ''
}

const nextStep = () => {
  if (currentStep.value < steps.length - 1) {
    currentStep.value++

    // Auto-fetch branches when entering branch step
    if (currentStep.value === 3 && branches.value.length === 0) {
      fetchBranches()
    }
  }
}

const prevStep = () => {
  if (currentStep.value > 0) currentStep.value--
}

const validateRepository = async () => {
  try {
    validatingRepo.value = true
    repoValidation.value = null
    const res = await axios.post('/deployments/validate-repo', {
      repo_url: form.value.repo_url,
      repo_type: form.value.repo_type,
      url_type: form.value.url_type,
      access_token: form.value.access_token,
    })
    repoValidation.value = res.data
  } catch (error) {
    repoValidation.value = { valid: false, message: 'Validation failed: ' + (error.response?.data?.message || error.message) }
  } finally {
    validatingRepo.value = false
  }
}

const fetchBranches = async () => {
  try {
    fetchingBranches.value = true
    const res = await axios.post('/deployments/branches', {
      repo_url: form.value.repo_url,
      repo_type: form.value.repo_type,
      url_type: form.value.url_type,
      access_token: form.value.access_token,
    })
    if (res.data.success) {
      branches.value = res.data.branches
      // Auto-select main or master if available
      if (branches.value.includes('main')) {
        form.value.branch = 'main'
      } else if (branches.value.includes('master')) {
        form.value.branch = 'master'
      }
    } else {
      showAlert('danger', 'Failed to fetch branches: ' + (res.data.error || 'Unknown error'))
    }
  } catch (error) {
    showAlert('danger', error.response?.data?.error || error.response?.data?.message || 'Failed to fetch branches')
  } finally {
    fetchingBranches.value = false
  }
}

const createDeployment = async () => {
  try {
    submitting.value = true
    const res = await axios.post('/deployments', {
      domain: form.value.domain,
      repo_url: form.value.repo_url,
      repo_type: form.value.repo_type,
      url_type: form.value.url_type,
      access_token: (form.value.repo_type === 'private' && form.value.url_type === 'https') ? form.value.access_token : null,
      branch: form.value.branch,
    })
    showAlert('success', res.data.message)
    // Redirect to deployments dashboard
    setTimeout(() => router.visit('/deployments'), 1000)
  } catch (error) {
    showAlert('danger', error.response?.data?.error || 'Failed to create deployment')
  } finally {
    submitting.value = false
  }
}

const goBack = () => {
  router.visit('/deployments')
}

const loadSshKey = async () => {
  if (sshKey.value) return; // Already loaded
  try {
    loadingSshKey.value = true;
    sshKeyError.value = '';
    const res = await axios.get('/deployments/ssh-key');
    if (res.data.success) {
      sshKey.value = res.data.public_key;
    } else {
      sshKeyError.value = res.data.error || 'Failed to load SSH key';
    }
  } catch (error) {
    sshKeyError.value = 'Failed to fetch SSH key.';
  } finally {
    loadingSshKey.value = false;
  }
}

const copySshKey = () => {
  navigator.clipboard.writeText(sshKey.value);
  copiedSshKey.value = true;
  setTimeout(() => copiedSshKey.value = false, 2000);
}

import { watch } from 'vue'
watch(() => form.value.url_type, (newVal) => {
  if (newVal === 'ssh') {
    loadSshKey();
  }
})

watch(currentStep, (newStep) => {
  if (newStep === 2 && form.value.url_type === 'ssh') {
    loadSshKey();
  }
})

watch(searchQuery, () => {
  currentPage.value = 1
})

const showYamlModal = ref(false)
const selectedPreset = ref('universal')
const copiedYaml = ref(false)

const openYamlModal = () => {
  showYamlModal.value = true
}

const copyYamlContent = () => {
  const text = yamlPresets[selectedPreset.value] || ''
  navigator.clipboard.writeText(text)
  copiedYaml.value = true
  setTimeout(() => copiedYaml.value = false, 2000)
}

const yamlPresets = {
  universal: `# ==============================================================================
# Nimbus Deployment Specification (nimbus.yaml)
# Place this file in the root of your repository.
# ==============================================================================
version: 1

# 1. Runtimes: Nimbus verifies or auto-activates required versions
runtime:
  node: 20            # e.g., 18, 20, 22
  php: 8.2            # e.g., 8.1, 8.2, 8.3, 8.4
  python: 3.10        # e.g., 3.10, 3.11, 3.12 (optional)

# 2. Dependency Installation (runs from repository root)
install:
  - npm ci --prefer-offline
  # - composer install --no-dev --optimize-autoloader

# 3. Build & Preparation
build:
  - npm run build

# 4. Environment Variables (.env)
env:
  NODE_ENV: production
  PORT: "3000"

# 5. Nginx Web Server / Reverse Proxy Configuration
nginx:
  # Option A: Reverse Proxy to Node.js / Python / Go app running on a local port
  proxy_pass: "http://127.0.0.1:3000"
  
  # Option B: Traditional PHP / Static document root (mutually exclusive with proxy_pass)
  # root: public
  # php_version: 8.2

# 6. PM2 Process Manager (Recommended for Node.js / Next.js / Express / Nuxt / NestJS)
pm2:
  name: my-app
  script: dist/index.js       # or server.js, npm -- start, etc.
  instances: max              # or 1, 2, 'max'
  exec_mode: cluster          # cluster or fork
  env:
    PORT: 3000
    NODE_ENV: production

# 7. Supervisor (Optional alternative for Python, Go, or PHP queue workers)
# supervisor:
#   program: queue-worker
#   config: |
#     [program:queue-worker]
#     command=php artisan queue:work --sleep=3 --tries=3
#     directory={domainPath}
#     autostart=true
#     autorestart=true
#     user=www-data
`,

  nodejs: `# ==============================================================================
# Nimbus - Node.js / Next.js / Express / PM2 Stack (nimbus.yaml)
# ==============================================================================
version: 1

runtime:
  node: 20

install:
  - npm ci

build:
  - npm run build

env:
  NODE_ENV: production
  PORT: "3000"

# Nginx automatically proxies incoming domain traffic to your PM2 app
nginx:
  proxy_pass: "http://127.0.0.1:3000"

# PM2 starts or reloads your application with zero downtime
pm2:
  name: node-service
  script: npm
  args: "run start"
  instances: max
  exec_mode: cluster
  watch: false
  env:
    PORT: 3000
    NODE_ENV: production
`,

  laravel: `# ==============================================================================
# Nimbus - Laravel / PHP Stack (nimbus.yaml)
# ==============================================================================
version: 1

runtime:
  php: 8.2
  node: 20

install:
  - composer install --no-dev --optimize-autoloader
  - npm ci

build:
  - npm run build
  - php artisan config:cache
  - php artisan route:cache
  - php artisan view:cache
  - php artisan migrate --force

env:
  APP_ENV: production
  APP_DEBUG: "false"

nginx:
  root: public
  php_version: 8.2

# Background queue worker managed by Supervisor
supervisor:
  program: laravel-worker
  config: |
    [program:laravel-worker]
    command=php artisan queue:work --sleep=3 --tries=3 --max-time=3600
    directory={domainPath}
    autostart=true
    autorestart=true
    user=www-data
    numprocs=2
    redirect_stderr=true
    stdout_logfile={domainPath}/logs/worker.log
`,

  python: `# ==============================================================================
# Nimbus - Python FastAPI / Flask / Django Stack (nimbus.yaml)
# ==============================================================================
version: 1

runtime:
  python: 3.10

install:
  - python3 -m venv venv
  - venv/bin/pip install --upgrade pip
  - venv/bin/pip install -r requirements.txt

build:
  # - venv/bin/python manage.py migrate --noinput
  # - venv/bin/python manage.py collectstatic --noinput

env:
  PYTHONUNBUFFERED: "1"
  PORT: "8000"

nginx:
  proxy_pass: "http://127.0.0.1:8000"

pm2:
  name: python-app
  script: venv/bin/uvicorn
  args: "main:app --host 127.0.0.1 --port 8000 --workers 4"
  interpreter: none
  env:
    PORT: 8000
`
}

const downloadExampleYaml = (presetKey = 'universal') => {
  const content = yamlPresets[presetKey] || yamlPresets.universal
  const blob = new Blob([content], { type: 'text/yaml' })
  const url = window.URL.createObjectURL(blob)
  const link = document.createElement('a')
  link.href = url
  link.download = 'nimbus.yaml'
  document.body.appendChild(link)
  link.click()
  document.body.removeChild(link)
  window.URL.revokeObjectURL(url)
}
</script>


