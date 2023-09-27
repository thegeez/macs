var popup_search_str = "";
var popup_search_debounce_timer = null;
var popup_search_highlight_index = 0;

var popup_empty_sugestions_string = "No suggestions available";
var popup_help_sugestions_string = "Type to find usernames"

function mentionIndexSuggestions() {
    var popup = document.getElementById("mention_popup");
    if (!popup) { return; }

    var highlight_idx = popup_search_highlight_index;
    if (highlight_idx > popup.childNodes.length - 2) { // also skip close
        highlight_idx = popup.childNodes.length - 2;
        popup_search_highlight_index = highlight_idx;
    } else {
        if (highlight_idx < 0) {
            highlight_idx = 0;
            popup_search_highlight_index = 0;
        }
    }
    highlight_idx = highlight_idx + 1; // skip close button
    for (var i = 1; i < popup.childNodes.length; i++) {
        var childNode = popup.childNodes[i];
        if (childNode && childNode.setAttribute) {
            if (highlight_idx == i) {
                childNode.setAttribute("class","highlight");
            } else {
                childNode.setAttribute("class","");
            }
        }
    }
}

function insertUsernameByClick(username) {
    var popup = document.getElementById("mention_popup");
    if (!popup) { return; }

    var textarea_el = popup.parentNode.getElementsByTagName("textarea")[0];
    if (!textarea_el) { return; }

    var to_insert = username;
    to_insert = to_insert.substring(popup_search_str.length || 0); // chop of already typed part
    textarea_el.setRangeText(to_insert, textarea_el.selectionStart, textarea_el.selectionEnd, "end");
    closeMentionPopup(textarea_el);

}

function mentionReplaceSuggestions(suggestions) {
    var popup = document.getElementById("mention_popup");
    if (!popup) { return; }
    var suggestions_by_username = {};

    // keep close button at 0
    for (var i = popup.childNodes.length; i > 0; i--) {
        var childNode = popup.childNodes[i];
        if (childNode) {
            //popup.removeChild(childNode);
            childNode.remove();
        }
    }
    if (suggestions && suggestions.length > 0){
        for (idx in suggestions) {
            var suggestion = suggestions[idx];
            var username = suggestion.username;
            var entry = document.createElement("div");
            entry.setAttribute("data-username", username);
            entry.appendChild(document.createTextNode(username));
            entry.addEventListener("click", function() { insertUsernameByClick(username) },{once: true});
            popup.appendChild(entry);
        }
        mentionIndexSuggestions();
    } else {
        if (popup_search_str && popup_search_str.length > 1) {
            popup.appendChild(document.createTextNode(popup_empty_sugestions_string));
        } else {
            popup.appendChild(document.createTextNode(popup_help_sugestions_string));
        }
    }
}

function mentionAutoComplete() {
    if (popup_search_debounce_timer) {
        window.clearTimeout(popup_search_debounce_timer);
        popup_search_debounce_timer = null;
    }

    var link = "/api/mention_autocomplete?str=" + popup_search_str;
    var xhttp = new XMLHttpRequest();
    xhttp.onreadystatechange = function() {
        if (this.readyState == 4 && this.status == 200) {
            var suggestions = JSON.parse(xhttp.responseText);
            mentionReplaceSuggestions(suggestions);
        }
    };
    xhttp.open("GET", link, true);
    xhttp.send();



    
    // window.setTimeout(function() {
    //     var suggestions = [{username: "userone"}, {username: "two"}, {username: "four"}];
    //     mentionReplaceSuggestions(suggestions);
    // },
    //                   700);
}

function closeMentionPopup(textarea_el) {
    var popup = document.getElementById("mention_popup");
    if (popup) {
        textarea_el.parentNode.removeChild(popup);
        textarea_el.focus();
        popup_search_str = "";
        popup_search_highlight_index = 0;
        if (popup_search_debounce_timer) {
            window.clearTimeout(popup_search_debounce_timer);
            popup_search_debounce_timer = null;
        }
    }
}

// e.which == 64 == @
// e.which == 27 == ESC
// e.which == 32 == space
// e.which == 13 == enter
// var kc_at = 64;
// var kc_esc = 27;
// var kc_space = 32;
// var kc_enter = 13;
// var kc_up = 38;
// var kc_down = 40;
// var kc_left = 37;
// var kc_right = 39;
// var kc_backspace = 8;

var key_at = "@";
var key_esc = "Escape";
var key_space = " ";
var key_enter = "Enter";
var key_up = "ArrowUp";
var key_down = "ArrowDown";
var key_left = "ArrowLeft";
var key_right = "ArrowRight";
var key_backspace = "Backspace";

function mentionKeyHandle(textarea_el, e) {
    if (e.key == key_esc) { // esc only fires keyup, not keypress
        var popup = document.getElementById("mention_popup");
        if (popup) {
            closeMentionPopup(textarea_el);
        }
        return;
    } else  if (e.key == key_backspace) {
        var popup = document.getElementById("mention_popup");
        if (popup) {
            if (popup_search_str.length == 0) {
                closeMentionPopup(textarea_el);
                return;
            }
            popup_search_str = popup_search_str.substring(0, popup_search_str.length - 1);
            if (!popup_search_debounce_timer) {
                popup_search_debounce_timer = window.setTimeout(mentionAutoComplete, 200);
            }
        }
        return;
    } else if (// e.key == key_esc || // handled in mentionKeyUp
        e.key == key_space) {
        closeMentionPopup(textarea_el);

        return;
    } else if (e.key == key_enter) {
        var popup = document.getElementById("mention_popup");
        if (popup) {
            try {
                var cn = popup.childNodes[popup_search_highlight_index + 1];
                if (!cn) { return; }
                var to_insert = cn.getAttribute("data-username");
                if (to_insert == popup_empty_sugestions_string ||
                    to_insert == popup_help_sugestions_string) { return; }
                to_insert = to_insert.substring(popup_search_str.length || 0); // chop of already typed part
                textarea_el.setRangeText(to_insert, textarea_el.selectionStart, textarea_el.selectionEnd, "end");
                closeMentionPopup(textarea_el);
                e.preventDefault(); // do not insert enter chr too
                e.stopPropagation();
            } catch (e) {
                console.log("ex",e);
            }
        }
        return true;
    } else if (e.key == key_at) {
        var popup = document.getElementById("mention_popup");
        if (!popup) {
            popup = document.createElement("div");
            popup.setAttribute("id", "mention_popup");
            popup.setAttribute("class", "mention_popup");
            var close_btn = document.createElement("div");
            close_btn.setAttribute("class","close_btn");
            close_btn.addEventListener("click", function() { closeMentionPopup(textarea_el); },{once: true});
            close_btn.appendChild(document.createTextNode("close"));
            popup.appendChild(close_btn);
            if (popup_search_str && popup_search_str.length > 1) {
                popup.appendChild(document.createTextNode(popup_empty_sugestions_string));
            } else  {
                popup.appendChild(document.createTextNode(popup_help_sugestions_string));
            }
            
            textarea_el.insertAdjacentElement("afterend",popup);
        }
        return;
    }
    var popup = document.getElementById("mention_popup");
    if (popup) {
        popup_search_str = popup_search_str + e.key;
        if (!popup_search_debounce_timer) {
            popup_search_debounce_timer = window.setTimeout(mentionAutoComplete, 200);
        }
    }

}

function mentionKeyDown(textarea_el, e) {
    if (e.key == key_up ||
        e.key == key_left) {
        var popup = document.getElementById("mention_popup");
        if (popup) {
            popup_search_highlight_index--;
            mentionIndexSuggestions();
            e.preventDefault();
            e.stopPropagation();
            return false;
        }
    }
    if (e.key == key_down ||
        e.key == key_right) {
        var popup = document.getElementById("mention_popup");
        if (popup) {
            popup_search_highlight_index++;

            e.preventDefault();
            e.stopPropagation();
            mentionIndexSuggestions();
            return false;
        }
    }

}

function mentionKeyUp(textarea_el, e) {
    if (e.key == key_esc) { // esc only fires keyup, not keypress
        var popup = document.getElementById("mention_popup");
        if (popup) {
            closeMentionPopup(textarea_el);
        }
        return;
    }
}

function inline_log(el, e) {
    if (false) {
        const text_line_div = document.createElement("div");
        const text_line = document.createTextNode("LOG: " + e.key);
        text_line_div.appendChild(text_line);
        el.insertAdjacentElement("afterend",text_line_div);
    }
}

var textarea_onBlur_timeout = null;

function cancelTextarea_onBlur() {
    if (textarea_onBlur_timeout) {
        clearTimeout(textarea_onBlur_timeout);
        textarea_onBlur_timeout = null;
    }
}


function enhanceTextarea(el) {

    if (!el.getAttribute("wa-enhanced")) {
        el.addEventListener('focus', function(e) {
            el.parentNode.classList.add("form_active");
        });
        el.addEventListener('blur', function(e) {
            textarea_onBlur_timeout = setTimeout(function() { el.parentNode.classList.remove("form_active"); }, 500);
        });

        el.setAttribute("wa-enhanced", true);

        el.onkeyup = function(e) {
            inline_log(el, e);
            return mentionKeyUp(el, e);
        };
        el.onkeydown = function(e) {
            inline_log(el, e);
            return mentionKeyDown(el, e);
        }
        el.addEventListener('beforeinput', function(e_orig) {
            var e = null;
            if (e_orig.inputType == "insertText") {
                e = {'key': e_orig.data};
            } else if (e_orig.inputType == 'deleteContentBackward') {
                e = {'key': key_backspace};
            } else if (e_orig.inputType == 'insertLineBreak') {
                e = {'key': key_enter}
            }
            if(e) {
                e.preventDefault = function() { e_orig.preventDefault() };
                e.stopPropagation = function() { e_orig.stopPropagation() };

                mentionKeyHandle(el, e);
            }
        });
    };
}

function runEnhance(){
    var txas = document.querySelectorAll("textarea[data-wa-mention]");

    txas.forEach(function(el) {
        enhanceTextarea(el);
    });

}

function help_insertLink(e) {
    textarea_insert(e, "(https://<YOUR URL GOES HERE>)");
    event.preventDefault();
}

function help_insertImage(e) {
    textarea_insert(e, "![](https://<THE URL TO YOUR IMAGE GOES HERE>)");
    event.preventDefault();
    event.stopPropagation();
}

function textarea_insert(element, text) {
    var span_1 = element.parentNode;
    if (!span_1) { return; }
    var div_2 = span_1.parentNode;
    if (!div_2) { return; }
    var form = div_2.parentNode;
    if (!form) { return; }
    var textarea_el = form.getElementsByTagName("textarea")[0];
    if (!textarea_el) { return; }
    var to_insert = text
    textarea_el.setRangeText(to_insert, textarea_el.selectionStart, textarea_el.selectionEnd, "end");
    cancelTextarea_onBlur();
}

function popupPreview(textarea_el, text) {
    var closePreviewPopup = function() {
        htmx.remove(htmx.find('#modal'));
    }

    const popup = document.createElement("div");
    popup.setAttribute("id", "modal");
    const underDiv = document.createElement("div");
    underDiv.setAttribute("class", "modal-underlay");
    underDiv.addEventListener("click", function() { closePreviewPopup(); },{once: true});

    const contentDiv = document.createElement("div");
    contentDiv.setAttribute("class", "modal-content");

    const paneDiv = document.createElement("div");
    paneDiv.setAttribute("class", "modal-pane event_description");

    var close_btn = document.createElement("button");
    close_btn.appendChild(document.createTextNode("Close"));
    close_btn.addEventListener("click", function() { closePreviewPopup(); },{once: true});

    contentDiv.appendChild(paneDiv);
    contentDiv.appendChild(close_btn);

    const mainDiv = document.createElement("div");
    const textNode = document.createTextNode("Loading...");
    mainDiv.appendChild(textNode);

    paneDiv.appendChild(mainDiv);

    popup.appendChild(underDiv);
    popup.appendChild(contentDiv);

    document.body.insertAdjacentElement("beforeend", popup);

    if (text && text.length > 0) {
        var link = "/api/md_preview";
        var xhttp = new XMLHttpRequest();
        xhttp.onreadystatechange = function() {
            if (this.readyState == 4) {
                if (this.status == 200) {
                    mainDiv.removeChild(mainDiv.firstChild);
                    mainDiv.innerHTML = xhttp.responseText;
                } else {
                    mainDiv.removeChild(mainDiv.firstChild);
                    mainDiv.innerHTML = "[ERROR could not generate preview]";
                }
            }
        };
        xhttp.open("POST", link, true);
        xhttp.send(text);
    } else {
        mainDiv.removeChild(mainDiv.firstChild);
        mainDiv.innerHTML = "[Nothing to preview]";
    }
}

function showPreview(element) {
    event.preventDefault();
    
    var span_1 = element.parentNode;
    if (!span_1) { return; }
    var div_2 = span_1.parentNode;
    if (!div_2) { return; }
    var form = div_2.parentNode;
    if (!form) { return; }
    var textarea_el = form.getElementsByTagName("textarea")[0];
    if (!textarea_el) { return; }
    popupPreview(textarea_el, textarea_el.value);
}

var weekdays = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]

function selectUpdateDayOfWeekForSelect(id_prefix) {
    var day_of_week_str = "";
    try {
        const select_boxes = document.getElementsByTagName("select");
        const entries = {};
        for (var i = 0; i < select_boxes.length; i++) {
            var select_box = select_boxes[i];
            if (select_box.id.startsWith(id_prefix)) {
                entry_key = select_box.id.substring(id_prefix.length+1); // +1 for _
                entries[entry_key] = select_box.value;
            }
        }
        var d = new Date();
        d.setFullYear(parseInt(entries["year"]));
        d.setMonth(parseInt(entries["month"]) - 1);
        d.setUTCDate(parseInt(entries["day"]));

        d.setHours(12); // just make sure it's not near end of day

        var day_of_week_n = d.getDay();
        day_of_week_str = weekdays[day_of_week_n]
    } catch (e) {
        day_of_week_str = "";
    }
    var day_el = document.getElementById(id_prefix + "_day_of_week");
    if (day_el) {
        day_el.innerHTML = day_of_week_str;
    }
}

function selectDayOfWeekForSelect(id_prefix) {

    const select_boxes = document.getElementsByTagName("select");
    var last_select_box;
    for (var i = 0; i < select_boxes.length; i++) {
        var select_box = select_boxes[i];
        if (select_box.id.startsWith(id_prefix)) {
            last_select_box = select_box;
            select_box.addEventListener("change", function(e) { selectUpdateDayOfWeekForSelect(id_prefix) });
        }
    }
    if (last_select_box) {
        var day_el_id = id_prefix + "_day_of_week";
        if (!document.getElementById(day_el_id)) {
            var day_el = document.createElement("span");
            day_el.setAttribute("id", day_el_id);
            day_el.setAttribute("style", "padding-left: 10px");
            day_el.innerHTML = "";

            last_select_box.insertAdjacentElement("afterend", day_el);
        }
        selectUpdateDayOfWeekForSelect(id_prefix);
    }
    
}

var default_full_date_str = "Select a date";

function selectUpdateDayOfWeekForInput(id) {
    var full_date_str = "";
    try {
        const input_box = document.getElementById(id);

        if (input_box.value && input_box.value.length > 1) {
            var d = new Date(input_box.value);

            d.setHours(12); // just make sure it's not near end of day

            const options = { weekday: 'long', year: 'numeric', month: 'long', day: 'numeric' };

            var day_of_week_n = d.getDay();
            full_date_str = d.toLocaleDateString('en-US', options);
        } else {
            full_date_str = default_full_date_str;
        }

    } catch (e) {
        day_of_week_str = "";
    }
    var day_el = document.getElementById(id + "_full_date_str");
    if (day_el) {
        day_el.innerHTML = full_date_str;
    }
}


function selectDayOfWeekForInput(id) {
    const input_box = document.getElementById(id);

    if (input_box) {
        input_box.addEventListener("change", function(e) { selectUpdateDayOfWeekForInput(id) });
        var day_el_id = id + "_full_date_str";
        if (!document.getElementById(day_el_id)) {
            var day_el = document.getElementById(day_el_id);
            day_el.innerHTML = default_full_date_str;
            input_box.insertAdjacentElement("afterend", day_el);
        }
        selectUpdateDayOfWeekForInput(id);
    }
}

function selectDayOfWeek(id_prefix) {
    selectDayOfWeekForSelect(id_prefix);
    selectDayOfWeekForInput(id_prefix);
}

function hx_hide_comments() {
    post_tree_location_id = event.srcElement.getAttribute("data-post_tree_location_id");
    htmx.removeClass(event.srcElement.parentNode.children[1], "link_hide");
    htmx.addClass(event.srcElement, "link_hide");
    htmx.remove(htmx.find("div#post_tree_holder."+ post_tree_location_id ).children[0]);
    event.stopPropagation();
    event.preventDefault();

}

function hx_show_comments() {
    htmx.addClass(event.srcElement,"link_hide");
    htmx.removeClass(event.srcElement.parentNode.children[0], "link_hide");
}


function hx_toggle_show_more(id) {
    var el = htmx.find(id);
    htmx.toggleClass(el, 'closed')
    event.preventDefault();
    event.stopPropagation();
}

document.body.addEventListener("hx_inc_comment_count", function(evt){
    var post_tree_id = evt.detail.value;
    var hide_link_el = htmx.find("#comment_toggle_post_tree_"+ post_tree_id +"_hide");
    hide_link_el.innerHTML = hide_link_el.innerHTML.replace(/\d+/, function (v) { return parseInt(v) + 1 });
    var show_link_el = htmx.find("#comment_toggle_post_tree_"+ post_tree_id);
    show_link_el.innerHTML = show_link_el.innerHTML.replace(/\d+/, function (v) { return parseInt(v) + 1 });
})

document.body.addEventListener("htmx:afterSettle", function(evt){
    runEnhance();
})

function addTomSelect() {
    const ts = new TomSelect("#event_tags_join",{
	persist: false,
	//createOnBlur: true,
	create: true,
        plugins: {
	    remove_button:{
		title:'Remove this tag',
	    }
	},
        // minimum query length
	shouldLoad:function(query){
	    return query.length > 1;
	},
        createFilter: function(query) {
            return query.length > 1 && (query == query.replace(/[^a-z0-9]/g, '')) && !(/\d/.test(query.charAt(0)))
        },
        maxOptions: 10,
        preload: true,
        valueField: 'value',
	labelField: 'name',
        searchField: ['value'],
        load: function(query, callback) {
            if (query == "") {
                window.setTimeout(function() {
                    var default_options = [{"value": "standup", "name": "standup"},
                                           {"value": "improv", "name": "improv"},
                                           {"value": "show", "name": "show"},
                                           {"value": "class", "name": "class"},
                                           // {"value": "workshop", "name": "workshop"}
                                          ];
                    callback(default_options);
                }, 3);
            } else {
                var url = '/api/tags_autocomplete?q=' + encodeURIComponent(query);
	        fetch(url)
	            .then(response => response.json())
	            .then(json => {
	                callback(json.items);
	            }).catch(()=>{
	                callback();
	            });
            }
            
        },
        render: {
            option: function(item, escape) {
                return "<div>"+ escape(item.name) + "</div>";
            },
            item: function(item, escape) {
                    return "<div>"+ escape(item.name) + "</div>";
            }
        }
    });
}

window.addEventListener("load", function() {
    //runEnhance();
    selectDayOfWeek("event_event_date");

    if (document.getElementById("event_tags_join")) {
        addTomSelect();
    }
});

function closeModal(){
    htmx.remove(htmx.find('#modal'));
}

window.addEventListener("htmx:modalsAdded", function(){
    const modals = htmx.findAll("#modal");
    //console.log("modals: ", modals);
    for (var i = 0; i < modals.length; i++) {
        const modal = modals[i];

        const is_enhanced = modal.getAttribute("is_enhanced");
        //console.log("modal", modal, is_enhanced);
        const underlay = htmx.find(modal, ".modal-underlay");
        underlay.addEventListener("click", function() { closeModal(); }, {once: true});
        const close_btns = htmx.findAll(modal, "button.close");
        for (var j = 0; j < close_btns.length; j++) {
            const close_btn = close_btns[j];
            close_btn.addEventListener("click", function() { closeModal() }, {once: true});
        }
        modal.setAttribute("is_enhanced", true);
    }
});

window.addEventListener("htmx:responseError", function(e){
    //console.log("Got responseError", e.detail);
    //console.log("Was upload form?", e.detail.elt.getAttribute("data-upload-form"));
    if (e.detail.elt.getAttribute("data-upload-form")) {
        alert("The chosen file is not allowed to be uploaded");
    }
});



function registerImageSelection(el) {
    window.addEventListener("upload_center:image_url_selected",
                            function(e) {
                                console.log("do something with the selection! :) ", e.detail);
                            }, {once: true});
}

function registerImageSelectionEventHeaderImageUrl() {
    window.addEventListener("upload_center:image_url_selected",
                            function(e) {
                                let header_image_url_input = htmx.find('#event_header_image_url');
                                header_image_url_input.value = e.detail;
                                let header_image_url_preview_img = htmx.find('img#event_header_image_url_preview');
                                header_image_url_preview_img.src = e.detail;
                            }, {once: true});
}


function event_removeHeaderImageUrl() {
    let header_image_url_input = htmx.find('#event_header_image_url');
    header_image_url_input.value = "";
    let header_image_url_preview_img = htmx.find('img#event_header_image_url_preview');
    header_image_url_preview_img.src = "";

    return false;
}

function registerImageSelectionEventDescription() {
    window.addEventListener("upload_center:image_url_selected",
                            function(e) {
                                let description_textarea = htmx.find('#event_body');
                                let to_insert = "![](" + e.detail + ")\n\n"
                                description_textarea.setRangeText(to_insert, 0, 0, "end");
                            }, {once: true});
}


function upload_center_image_selected(el) {
    const event = new CustomEvent("upload_center:image_url_selected", {detail: el.getAttribute("data-image-url")});
    window.dispatchEvent(event);
}

function upload_center_submit(e) {
    var mc = document.getElementById("modal_content");
    if (mc) {
        var file_el = mc.querySelector("#_file");
        if (file_el) {
            var selected_file = file_el.value;
            if (selected_file.length > 0) {
                return true;
            } else {
                alert("Please select an image to upload");
                e.stopPropagation();
                e.preventDefault();
                return;
            }
        }
    }
}

window.addEventListener("htmx:reload_upload_center", function(e){
    htmx.ajax('GET','/users/uploads/center_reload',
              {
                  target: "#modal_content"
              })
});

window.addEventListener("htmx:beforeSwap", function(e) {
    if (e.detail.requestConfig && e.detail.requestConfig.parameters.success_action_redirect) {
        e.detail.shouldSwap = false;
        htmx.trigger(document.body, "htmx:reload_upload_center");
    }
});
