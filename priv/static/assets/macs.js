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



function inline_reply() {
    var us_el = event.srcElement;
    var parent_post_id = us_el.getAttribute("data-parent-post-id");

    var uniq_inline_reply_id = "reply_inline_" + parent_post_id;
    var orig = us_el.cloneNode(true);

    var form_el = document.getElementsByClassName("reply_form")[0];

    var form_action = form_el.getAttribute("action");

    // TODO not needed with hx
    // find ?page=2 query param
    var page_href = window.location.href;
    var page_regex = new RegExp('[?&]page(=([^&#]*)|&|#|$)');
    var page_results = page_regex.exec(page_href);
    var page_part_str = "";
    if (page_results && page_results[2]) {
        page_part_str = "?page=" + page_results[2];
    }

    var form_action = "/postings/posts/"+ parent_post_id +"/new-reply"+ page_part_str;

    var form_clone_el = form_el.cloneNode(true);

    var alerts_in_clone_els = form_clone_el.getElementsByClassName("alert");
    for (var i = alerts_in_clone_els.length - 1; i >= 0; i--) {
        form_clone_el.removeChild(alerts_in_clone_els[i]);
    }
    var alerts_in_clone_els = form_clone_el.getElementsByClassName("invalid-feedback");
    for (var i = alerts_in_clone_els.length - 1; i >= 0; i--) {
        form_clone_el.removeChild(alerts_in_clone_els[i]);
    }

    form_clone_el.setAttribute("action", form_action);

    var root_el = us_el.parentNode;

    var new_text_area = form_clone_el.getElementsByTagName("textarea")[0];
    new_text_area.value = "";
    new_text_area.setAttribute("placeholder","Type to reply ..");

    var hx_error_span = document.createElement("span");
    hx_error_span.setAttribute("id", "post_text_hx_error");
    hx_error_span.setAttribute("class", "invalid-feedback");
    new_text_area.insertAdjacentElement("afterend", hx_error_span);
    
    var cancel_fn = function(ev){
        var inline_form_el = document.getElementById(uniq_inline_reply_id);
        root_el.replaceChild(us_el,inline_form_el);
        ev.preventDefault();
    }

    var cn_el = document.createElement('a');
    cn_el.setAttribute("href", "#");
    cn_el.addEventListener("click", cancel_fn, {once: true});
    var ab_el = document.createElement('b');
    ab_el.appendChild(document.createTextNode("Cancel"));
    cn_el.appendChild(ab_el);

    var inline_form_el = document.createElement("div");
    inline_form_el.setAttribute("id",uniq_inline_reply_id);
    inline_form_el.appendChild(form_clone_el);
    var submit_el = inline_form_el.getElementsByTagName("button")[0];
    submit_el.parentNode.appendChild(cn_el);

    form_clone_el.setAttribute("data-hx-target", "div#" + uniq_inline_reply_id);
    form_clone_el.setAttribute("data-hx-post", form_action);

    root_el.replaceChild(inline_form_el, us_el);

    var text_area_el = root_el.getElementsByTagName("textarea")[0];
    text_area_el.removeAttribute("wa-enhanced")
    enhanceTextarea(text_area_el);

    htmx.process(inline_form_el);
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

function closePreviewPopup(textarea_el) {
    var popup = document.getElementById("md_preview_popup");
    if (popup) {
        textarea_el.parentNode.removeChild(popup);
        textarea_el.focus();
    }
}

function popupPreview(textarea_el, text) {
    const popup = document.createElement("div");
    popup.setAttribute("id", "md_preview_popup");
    popup.setAttribute("class", "md_preview_popup");
    const mainDiv = document.createElement("div");
    const textNode = document.createTextNode("Loading...");
    var close_btn = document.createElement("div");
    close_btn.setAttribute("class","close_btn");
    close_btn.addEventListener("click", function() { closePreviewPopup(textarea_el); },{once: true});
    close_btn.appendChild(document.createTextNode("[x] close"));
    popup.appendChild(close_btn);
    mainDiv.appendChild(textNode);
    popup.appendChild(mainDiv);
    textarea_el.insertAdjacentElement("beforebegin", popup);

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
            console.log(last_select_box);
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

            console.log(d.toLocaleDateString('en-US', options));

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

document.body.addEventListener("restoreReplyButton", function(evt){
    var parent_post_id = evt.detail.value;
    var reply_inline_id = "reply_inline_" + parent_post_id;

    var reply_inline_el = document.getElementById(reply_inline_id);

    var new_button = document.createElement("button");
    new_button.setAttribute("onclick", "inline_reply()");
    new_button.setAttribute("data-parent-post-id", parent_post_id);
    new_button.appendChild(document.createTextNode("Reply"));
    reply_inline_el.parentNode.replaceChild(new_button, reply_inline_el);
})

document.body.addEventListener("hide_post_during_edit", function(evt){
    var post_id = evt.detail.value;
    var post_el_id = "post_" + post_id;

    var post_el = document.getElementById(post_el_id);

    htmx.addClass(post_el, "post_hide");
})

document.body.addEventListener("hide_post_edit", function(evt){
    var post_id = evt.detail.value;
    var post_el_id = "post_" + post_id;

    var post_el = document.getElementById(post_el_id);

    htmx.removeClass(post_el, "post_hide");

    var post_edit_el_id = "post_edit_" + post_id;
    
    var post_edit_el = document.getElementById(post_edit_el_id);

    htmx.remove(post_edit_el);
})


document.body.addEventListener("htmx:afterSettle", function(evt){
    runEnhance();
})
