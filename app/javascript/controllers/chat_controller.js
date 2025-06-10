// app/javascript/controllers/chat_controller.js
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "messages", "input", "form", "submitBtn", "submitText", "loadingSpinner",
    "modalOverlay", "modalTitle", "modalBody", "documentReference", 
    "documentDate", "documentContent", "documentScore", "filtersPanel",
    "typeFilter", "dateFilter", "categoryFilter"
  ]

  connect() {
    this.currentFilters = {}
    this.scrollToBottom()
    
    // Focus input with safety check
    if (this.hasInputTarget) {
      this.inputTarget.focus()
    } else {
      const input = document.querySelector('[data-chat-target="input"]')
      if (input) input.focus()
    }
    
    // Add backup modal close functionality that doesn't rely on Stimulus
    this.setupBackupModalHandlers()
  }

  setupBackupModalHandlers() {
    // Backup ESC key handler
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') {
        const modal = document.querySelector('.modal-overlay:not(.hidden)')
        if (modal) {
          modal.classList.add('hidden')
        }
      }
    })
    
    // Backup background click handler
    document.addEventListener('click', (e) => {
      if (e.target.classList.contains('modal-overlay')) {
        e.target.classList.add('hidden')
      }
    })
  }

  sendMessage(event) {
    event.preventDefault()
    
    const input = this.hasInputTarget ? this.inputTarget : document.querySelector('[data-chat-target="input"]')
    const message = input ? input.value.trim() : ''
    if (!message) return

    // Add user message to chat
    this.addUserMessage(message)
    
    // Clear input and show loading state
    if (input) input.value = ""
    this.setLoadingState(true)
    
    // Build message with filters
    const messageWithFilters = this.buildFilteredMessage(message)
    
    fetch('/chat', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': this.getCSRFToken()
      },
      body: JSON.stringify({ message: messageWithFilters, filters: this.currentFilters })
    })
    .then(response => response.json())
    .then(data => {
      if (data.success) {
        this.addAssistantMessage(data.response, data.sources || [])
      } else {
        this.addErrorMessage(data.error || 'Sorry, something went wrong.')
      }
    })
    .catch(error => {
      console.error('Chat error:', error)
      this.addErrorMessage('Sorry, I encountered an error. Please try again.')
    })
    .finally(() => {
      this.setLoadingState(false)
      if (input) input.focus()
    })
  }

  buildFilteredMessage(message) {
    let filteredMessage = message
    
    // Add filter context to improve search
    if (this.currentFilters.type) {
      filteredMessage += ` (focus on ${this.currentFilters.type} documents)`
    }
    
    if (this.currentFilters.category) {
      filteredMessage += ` (category: ${this.currentFilters.category})`
    }
    
    if (this.currentFilters.dateRange) {
      filteredMessage += ` (from ${this.currentFilters.dateRange})`
    }
    
    return filteredMessage
  }

  toggleFilters() {
    if (this.hasFiltersPanelTarget) {
      this.filtersPanelTarget.classList.toggle('hidden')
    }
  }

  applyFilters() {
    this.currentFilters = {
      type: this.hasTypeFilterTarget ? this.typeFilterTarget.value : '',
      category: this.hasCategoryFilterTarget ? this.categoryFilterTarget.value : '',
      dateRange: this.hasDateFilterTarget ? this.dateFilterTarget.value : ''
    }
    
    // Update UI to show active filters
    this.updateFilterDisplay()
    
    // Hide filters panel
    if (this.hasFiltersPanelTarget) {
      this.filtersPanelTarget.classList.add('hidden')
    }
    
    // Show confirmation
    this.showFilterConfirmation()
  }

  clearFilters() {
    this.currentFilters = {}
    if (this.hasTypeFilterTarget) this.typeFilterTarget.value = ""
    if (this.hasDateFilterTarget) this.dateFilterTarget.value = ""
    if (this.hasCategoryFilterTarget) this.categoryFilterTarget.value = ""
    this.updateFilterDisplay()
    if (this.hasFiltersPanelTarget) {
      this.filtersPanelTarget.classList.add('hidden')
    }
  }

  updateFilterDisplay() {
    const filterBtn = document.querySelector('.filter-btn')
    const activeFilters = Object.values(this.currentFilters).filter(v => v).length
    
    if (activeFilters > 0) {
      filterBtn.innerHTML = `📁 Filters (${activeFilters})`
      filterBtn.classList.add('filter-active')
    } else {
      filterBtn.innerHTML = '📁 Filters'
      filterBtn.classList.remove('filter-active')
    }
  }

  showFilterConfirmation() {
    const activeFilters = Object.entries(this.currentFilters)
      .filter(([key, value]) => value)
      .map(([key, value]) => `${key}: ${value}`)
      .join(', ')
    
    if (activeFilters) {
      this.addSystemMessage(`Filters applied: ${activeFilters}`)
    }
  }

  clearHistory() {
    if (!confirm('Are you sure you want to clear the chat history?')) {
      return
    }

    fetch('/chat', {
      method: 'DELETE',
      headers: {
        'X-CSRF-Token': this.getCSRFToken()
      }
    })
    .then(response => {
      if (response.ok) {
        // Remove all messages except welcome message with safety check
        if (this.hasMessagesTarget) {
          const messages = this.messagesTarget.querySelectorAll('.message:not(.welcome-message .message)')
          messages.forEach(msg => msg.parentElement.remove())
          this.scrollToBottom()
        }
        
        if (this.hasInputTarget) {
          this.inputTarget.focus()
        }
      }
    })
    .catch(error => {
      console.error('Clear history error:', error)
    })
  }

  showDocument(event) {
    const documentId = event.currentTarget.dataset.documentId
    const documentRef = event.currentTarget.dataset.documentRef
    const documentDate = event.currentTarget.dataset.documentDate
    const documentScore = event.currentTarget.dataset.documentScore
    
    if (!documentId || documentId === 'undefined' || documentId === '') {
      this.showDocumentPreview(event.currentTarget, documentRef, documentDate, documentScore)
      return
    }
    
    // Show modal with loading state - with safety checks
    if (this.hasModalTitleTarget) {
      this.modalTitleTarget.textContent = "Document Details"
    }
    if (this.hasDocumentReferenceTarget) {
      this.documentReferenceTarget.textContent = documentRef || "Unknown Reference"
    }
    if (this.hasDocumentDateTarget) {
      this.documentDateTarget.textContent = documentDate || "No Date"
    }
    if (this.hasDocumentScoreTarget) {
      this.documentScoreTarget.textContent = documentScore ? `Relevance: ${documentScore}` : "Relevance: N/A"
    }
    if (this.hasDocumentContentTarget) {
      this.documentContentTarget.innerHTML = `
        <div class="loading-indicator">
          <div class="loading-spinner"></div>
          <p>Loading document content...</p>
        </div>
      `
    }
    if (this.hasModalOverlayTarget) {
      this.modalOverlayTarget.classList.remove('hidden')
    }
    
    // Store current document info for actions
    this.currentDocument = { id: documentId, ref: documentRef, date: documentDate }
    
    fetch(`/chat/document/${encodeURIComponent(documentId)}`, {
      headers: {
        'X-CSRF-Token': this.getCSRFToken()
      }
    })
    .then(response => response.json())
    .then(data => {
      if (data.success) {
        const content = data.document.full_content || data.document.content || "No content available"
        if (this.hasDocumentContentTarget) {
          this.documentContentTarget.innerHTML = `<div class="document-text">${this.escapeHtml(content)}</div>`
        }
      } else {
        if (this.hasDocumentContentTarget) {
          this.documentContentTarget.innerHTML = `
            <div class="error-message">
              Failed to load document: ${data.error}
            </div>
          `
        }
      }
    })
    .catch(error => {
      console.error('Document fetch error:', error)
      if (this.hasDocumentContentTarget) {
        this.documentContentTarget.innerHTML = `
          <div class="error-message">
            Error loading document. Please try again.
            <br><small>Error: ${error.message}</small>
          </div>
        `
      }
    })
  }

  showDocumentPreview(element, documentRef, documentDate, documentScore) {
    const previewElement = element.querySelector('.source-preview')
    const preview = previewElement ? previewElement.textContent : 'No preview available'
    
    // Update modal content with safety checks
    if (this.hasModalTitleTarget) {
      this.modalTitleTarget.textContent = "Document Preview"
    }
    if (this.hasDocumentReferenceTarget) {
      this.documentReferenceTarget.textContent = documentRef || "Unknown Reference"
    }
    if (this.hasDocumentDateTarget) {
      this.documentDateTarget.textContent = documentDate || "No Date"
    }
    if (this.hasDocumentScoreTarget) {
      this.documentScoreTarget.textContent = documentScore ? `Relevance: ${documentScore}` : "Relevance: N/A"
    }
    if (this.hasDocumentContentTarget) {
      this.documentContentTarget.innerHTML = `
        <div class="preview-notice">
          <p><strong>Note:</strong> This is a preview of the document content. Full document may not be available.</p>
        </div>
        <div class="preview-content">
          ${this.escapeHtml(preview)}
        </div>
      `
    }
    if (this.hasModalOverlayTarget) {
      this.modalOverlayTarget.classList.remove('hidden')
    }
    
    this.currentDocument = { ref: documentRef, date: documentDate }
  }

  copyDocumentLink() {
    if (!this.currentDocument) return
    
    const link = `${window.location.origin}/chat?doc=${encodeURIComponent(this.currentDocument.ref)}`
    navigator.clipboard.writeText(link).then(() => {
      this.showNotification('Document link copied to clipboard!')
    })
  }

  downloadDocument() {
    if (!this.currentDocument) return
    
    const content = this.documentContentTarget.textContent
    const filename = `${this.currentDocument.ref.replace(/[^a-z0-9]/gi, '_')}.txt`
    
    const blob = new Blob([content], { type: 'text/plain' })
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = filename
    a.click()
    URL.revokeObjectURL(url)
    
    this.showNotification('Document downloaded!')
  }

  closeModal() {
    if (this.hasModalOverlayTarget) {
      this.modalOverlayTarget.classList.add('hidden')
    } else {
      // Fallback if Stimulus target is missing
      const modal = document.querySelector('.modal-overlay')
      if (modal) {
        modal.classList.add('hidden')
      }
    }
    this.currentDocument = null
  }

  stopPropagation(event) {
    event.stopPropagation()
  }

  addUserMessage(message) {
    const messageHtml = `
      <div class="message user-message">
        <div class="message-content">
          ${this.escapeHtml(message)}
        </div>
      </div>
    `
    
    if (this.hasMessagesTarget) {
      this.messagesTarget.insertAdjacentHTML('beforeend', messageHtml)
    } else {
      // Fallback
      const messages = document.querySelector('[data-chat-target="messages"]')
      if (messages) {
        messages.insertAdjacentHTML('beforeend', messageHtml)
      }
    }
    this.scrollToBottom()
  }

  addAssistantMessage(response, sources) {
    const sourcesHtml = sources.length > 0 ? this.buildSourcesHtml(sources) : ''
    
    const messageHtml = `
      <div class="message assistant-message">
        <div class="message-content">
          ${this.formatResponse(response)}
          ${sourcesHtml}
        </div>
      </div>
    `
    
    if (this.hasMessagesTarget) {
      this.messagesTarget.insertAdjacentHTML('beforeend', messageHtml)
    } else {
      // Fallback
      const messages = document.querySelector('[data-chat-target="messages"]')
      if (messages) {
        messages.insertAdjacentHTML('beforeend', messageHtml)
      }
    }
    this.scrollToBottom()
    
    // Add click listeners to source items
    if (sources.length > 0) {
      setTimeout(() => {
        const messagesContainer = this.hasMessagesTarget ? this.messagesTarget : document.querySelector('[data-chat-target="messages"]')
        if (messagesContainer) {
          const sourceItems = messagesContainer.querySelectorAll('.source-item[data-document-id]:not([data-listener])')
          
          sourceItems.forEach(item => {
            item.setAttribute('data-listener', 'true')
            item.addEventListener('click', this.showDocument.bind(this))
          })
        }
      }, 100)
    }
  }

  addSystemMessage(message) {
    const messageHtml = `
      <div class="message assistant-message">
        <div class="message-content" style="background: #e8f5e8; border-left: 4px solid #28a745;">
          <small><strong>System:</strong> ${this.escapeHtml(message)}</small>
        </div>
      </div>
    `
    
    if (this.hasMessagesTarget) {
      this.messagesTarget.insertAdjacentHTML('beforeend', messageHtml)
    } else {
      // Fallback
      const messages = document.querySelector('[data-chat-target="messages"]')
      if (messages) {
        messages.insertAdjacentHTML('beforeend', messageHtml)
      }
    }
    this.scrollToBottom()
  }

  addErrorMessage(error) {
    const messageHtml = `
      <div class="message assistant-message">
        <div class="message-content">
          <div class="error-message">
            ${this.escapeHtml(error)}
          </div>
        </div>
      </div>
    `
    
    if (this.hasMessagesTarget) {
      this.messagesTarget.insertAdjacentHTML('beforeend', messageHtml)
    } else {
      // Fallback
      const messages = document.querySelector('[data-chat-target="messages"]')
      if (messages) {
        messages.insertAdjacentHTML('beforeend', messageHtml)
      }
    }
    this.scrollToBottom()
  }

  buildSourcesHtml(sources) {
    if (!sources || sources.length === 0) return ''
    
    const sourceItems = sources.map((source, index) => {
      const id = source.id || `source-${Date.now()}-${index}`
      const reference = source.reference || 'Unknown Reference'
      const date = source.date || 'No date'
      const preview = source.preview || 'No preview available'
      const score = source.score || 'N/A'
      
      return `
        <div class="source-item" 
             data-document-id="${this.escapeHtml(id)}"
             data-document-ref="${this.escapeHtml(reference)}"
             data-document-date="${this.escapeHtml(date)}"
             data-document-score="${score}"
             title="Click to view document">
          <div class="source-main">
            <div class="source-ref">${this.escapeHtml(reference)}</div>
            <div class="source-preview">${this.escapeHtml(preview)}</div>
          </div>
          <div class="source-meta">
            <div class="source-date">${date}</div>
            <div class="source-score">Score: ${score}</div>
          </div>
        </div>
      `
    }).join('')

    return `
      <div class="message-sources">
        <h4>📄 Source Documents (Click to view):</h4>
        ${sourceItems}
      </div>
    `
  }

  formatResponse(response) {
    let formatted = this.escapeHtml(response)
    
    // Convert multiple line breaks to paragraphs
    formatted = formatted.replace(/\n\n+/g, '</p><p>')
    
    // Convert single line breaks to <br>
    formatted = formatted.replace(/\n/g, '<br>')
    
    // Wrap in paragraph tags
    formatted = `<p>${formatted}</p>`
    
    // Clean up empty paragraphs
    formatted = formatted.replace(/<p><\/p>/g, '')
    formatted = formatted.replace(/<p><br><\/p>/g, '')
    
    // Enhance legal document references
    formatted = formatted.replace(/\[([^\]]+)\]/g, '<strong class="legal-ref">[$1]</strong>')
    
    // Enhance section references
    formatted = formatted.replace(/\b(Section|Article|Chapter|Title|Part)\s+([IVX\d]+[A-Za-z]?)\b/g, '<strong class="section-ref">$1 $2</strong>')
    
    return formatted
  }

  showNotification(message) {
    const notification = document.createElement('div')
    notification.className = 'notification'
    notification.textContent = message
    notification.style.cssText = `
      position: fixed;
      top: 20px;
      right: 20px;
      background: #28a745;
      color: white;
      padding: 1rem;
      border-radius: 6px;
      z-index: 2000;
      animation: slideIn 0.3s ease-out;
    `
    
    document.body.appendChild(notification)
    
    setTimeout(() => {
      notification.style.animation = 'slideOut 0.3s ease-out'
      setTimeout(() => {
        document.body.removeChild(notification)
      }, 300)
    }, 3000)
  }

  setLoadingState(loading) {
    const submitBtn = this.hasSubmitBtnTarget ? this.submitBtnTarget : document.querySelector('[data-chat-target="submitBtn"]')
    const submitText = this.hasSubmitTextTarget ? this.submitTextTarget : document.querySelector('[data-chat-target="submitText"]')
    const loadingSpinner = this.hasLoadingSpinnerTarget ? this.loadingSpinnerTarget : document.querySelector('[data-chat-target="loadingSpinner"]')
    
    if (submitBtn) {
      submitBtn.disabled = loading
    }
    
    if (loading) {
      if (submitText) submitText.classList.add('hidden')
      if (loadingSpinner) loadingSpinner.classList.remove('hidden')
    } else {
      if (submitText) submitText.classList.remove('hidden')
      if (loadingSpinner) loadingSpinner.classList.add('hidden')
    }
  }

  scrollToBottom() {
    setTimeout(() => {
      if (this.hasMessagesTarget) {
        this.messagesTarget.scrollTop = this.messagesTarget.scrollHeight
      } else {
        // Fallback if target is missing
        const messages = document.querySelector('[data-chat-target="messages"]')
        if (messages) {
          messages.scrollTop = messages.scrollHeight
        }
      }
    }, 100)
  }

  escapeHtml(text) {
    const div = document.createElement('div')
    div.textContent = text || ''
    return div.innerHTML
  }

  getCSRFToken() {
    const token = document.querySelector('meta[name="csrf-token"]')
    return token ? token.getAttribute('content') : ''
  }

  // Handle Enter key submission
  inputTargetConnected() {
    const input = this.hasInputTarget ? this.inputTarget : document.querySelector('[data-chat-target="input"]')
    if (input) {
      input.addEventListener('keydown', (event) => {
        if (event.key === 'Enter' && !event.shiftKey) {
          event.preventDefault()
          this.sendMessage(event)
        }
      })
    }
  }

  // Handle Escape key to close modal
  modalOverlayTargetConnected() {
    // This is now handled by setupBackupModalHandlers
    // but keeping this method for compatibility
  }
}