///|
test "xml_escape empty string" {
  inspect(@core.xml_escape(""), content="")
}

///|
test "xml_escape plain text" {
  inspect(@core.xml_escape("hello"), content="hello")
}

///|
test "xml_escape ampersand" {
  inspect(@core.xml_escape("&"), content="&amp;")
}

///|
test "xml_escape angle brackets" {
  inspect(@core.xml_escape("<>"), content="&lt;&gt;")
}

///|
test "xml_escape quotes" {
  inspect(@core.xml_escape("\""), content="&quot;")
}

///|
test "xml_escape mixed content" {
  inspect(@core.xml_escape("a & b"), content="a &amp; b")
}

///|
test "xml_escape all special chars" {
  inspect(@core.xml_escape("&<>\""), content="&amp;&lt;&gt;&quot;")
}

///|
test "xml_escape complex example" {
  inspect(
    @core.xml_escape("Hello \"world\" & <tag>"),
    content="Hello &quot;world&quot; &amp; &lt;tag&gt;",
  )
}
