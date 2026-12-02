local DocCache = require("document/doccache")
local Document = require("document/document")
local KoptInterface = require("document/koptinterface")
local ReaderMenu = require("apps/reader/modules/readermenu")
local UIManager = require("ui/uimanager")
local Screen = require("device").screen
local logger = require("logger")

local SETTING_KEY = "pdf_original_first_page"

-- Default to enabled on first run
if G_reader_settings:hasNot(SETTING_KEY) then
    G_reader_settings:makeTrue(SETTING_KEY)
end

local function isEnabled()
    return G_reader_settings:isTrue(SETTING_KEY)
end

-- 1. Bypass KoptInterface optimizations & background cleanup on page 1
local orig_getPageBBox = KoptInterface.getPageBBox
function KoptInterface:getPageBBox(doc, pageno)
    if pageno == 1 and isEnabled() then
        local native_size = Document.getNativePageDimensions(doc, pageno)
        return { x0 = 0, y0 = 0, x1 = native_size.w, y1 = native_size.h }
    end
    return orig_getPageBBox(self, doc, pageno)
end

local orig_getPageDimensions = KoptInterface.getPageDimensions
function KoptInterface:getPageDimensions(doc, pageno, zoom, rotation)
    if pageno == 1 and isEnabled() then
        return Document.getPageDimensions(doc, pageno, zoom, rotation)
    end
    return orig_getPageDimensions(self, doc, pageno, zoom, rotation)
end

local orig_renderPage = KoptInterface.renderPage
function KoptInterface:renderPage(doc, pageno, rect, zoom, rotation, gamma, saturation, hinting)
    if pageno == 1 and isEnabled() then
        local orig_bg = doc.configurable.background_cleanup
        doc.configurable.background_cleanup = 0
        local ok, res = pcall(Document.renderPage, doc, pageno, rect, zoom, rotation, 1.0, 1.0, hinting)
        doc.configurable.background_cleanup = orig_bg
        if ok then return res end
        error(res)
    end
    return orig_renderPage(self, doc, pageno, rect, zoom, rotation, gamma, saturation, hinting)
end

local orig_getCoverPageImage = KoptInterface.getCoverPageImage
function KoptInterface:getCoverPageImage(doc)
    local orig_bg = doc.configurable.background_cleanup
    doc.configurable.background_cleanup = 0
    local ok, res = pcall(orig_getCoverPageImage, self, doc)
    doc.configurable.background_cleanup = orig_bg
    if ok then return res end
    error(res)
end

local orig_hintPage = KoptInterface.hintPage
function KoptInterface:hintPage(doc, pageno, zoom, rotation, gamma, saturation)
    if pageno == 1 and isEnabled() then
        return Document.hintPage(doc, pageno, zoom, rotation, 1.0, 1.0)
    end
    return orig_hintPage(self, doc, pageno, zoom, rotation, gamma, saturation)
end

local orig_drawPage = KoptInterface.drawPage
function KoptInterface:drawPage(doc, target, x, y, rect, pageno, zoom, rotation, gamma, saturation)
    if pageno == 1 and isEnabled() then
        if doc.configurable.nightmode_document == 1 and Screen.night_mode then
            return Document.drawPageInverted(doc, target, x, y, rect, pageno, zoom, rotation, 1.0, 1.0)
        end
        return Document.drawPage(doc, target, x, y, rect, pageno, zoom, rotation, 1.0, 1.0)
    end
    return orig_drawPage(self, doc, target, x, y, rect, pageno, zoom, rotation, gamma, saturation)
end

-- 2. Add in-app toggle under Document (typeset) menu
local orig_menu_init = ReaderMenu.init
function ReaderMenu:init(...)
    orig_menu_init(self, ...)
    self:registerToMainMenu({
        name = "pdf_original_first_page_patch",
        addToMainMenu = function(_, menu_items)
            menu_items.pdf_original_first_page = {
                text = "Render PDF first page in original",
                sorting_hint = "typeset",
                enabled_func = function()
                    return self.ui and self.ui.document and self.ui.document.koptinterface ~= nil
                end,
                checked_func = isEnabled,
                callback = function()
                    G_reader_settings:flipNilOrFalse(SETTING_KEY)
                    DocCache:clear()
                    if self.ui then
                        if self.ui.document then
                            self.ui.document.tile_cache_validity_ts = os.time()
                        end
                        if self.ui.view then
                            self.ui.view:recalculate()
                        end
                        UIManager:setDirty(self.ui, "full")
                    end
                end,
            }
        end,
    })
end

logger.info("UserPatch: 2-pdf-original-first-page loaded")
